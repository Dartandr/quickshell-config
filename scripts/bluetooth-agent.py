#!/usr/bin/env python3
import argparse
import json
import signal
import sys
import uuid

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib


BLUEZ_SERVICE = "org.bluez"
AGENT_MANAGER_IFACE = "org.bluez.AgentManager1"
AGENT_IFACE = "org.bluez.Agent1"
DEVICE_IFACE = "org.bluez.Device1"
PROPERTIES_IFACE = "org.freedesktop.DBus.Properties"


class BluezRejected(dbus.DBusException):
    _dbus_error_name = "org.bluez.Error.Rejected"


class BluezCanceled(dbus.DBusException):
    _dbus_error_name = "org.bluez.Error.Canceled"


def dbus_to_plain(value):
    if isinstance(value, dbus.String):
        return str(value)
    if isinstance(value, dbus.ObjectPath):
        return str(value)
    if isinstance(value, dbus.Boolean):
        return bool(value)
    if isinstance(value, (dbus.Int16, dbus.Int32, dbus.Int64, dbus.UInt16, dbus.UInt32, dbus.UInt64, dbus.Byte)):
        return int(value)
    if isinstance(value, dbus.Double):
        return float(value)
    if isinstance(value, (dbus.Array, list, tuple)):
        return [dbus_to_plain(item) for item in value]
    if isinstance(value, (dbus.Dictionary, dict)):
        return {str(dbus_to_plain(key)): dbus_to_plain(item) for key, item in value.items()}
    return value


class Agent(dbus.service.Object):
    def __init__(self, bus, path, timeout, auto_accept):
        super().__init__(bus, path)
        self.bus = bus
        self.path = path
        self.timeout = timeout
        self.auto_accept = auto_accept
        self.pending = {}
        self.shutdown = None

    def emit(self, event):
        print(json.dumps(event, ensure_ascii=False), flush=True)

    def device_info(self, device):
        info = {"path": str(device)}
        try:
            obj = self.bus.get_object(BLUEZ_SERVICE, device)
            props = dbus.Interface(obj, PROPERTIES_IFACE).GetAll(DEVICE_IFACE)
        except dbus.DBusException:
            return info

        plain = dbus_to_plain(props)
        info.update(
            {
                "address": plain.get("Address", ""),
                "name": plain.get("Alias") or plain.get("Name") or plain.get("Address", ""),
                "icon": plain.get("Icon", ""),
                "paired": plain.get("Paired", False),
                "connected": plain.get("Connected", False),
                "trusted": plain.get("Trusted", False),
            }
        )
        return info

    def add_pending(self, kind, device, reply, error, value_type=None, **payload):
        request_id = str(uuid.uuid4())

        if self.auto_accept and value_type is None:
            self.emit({"type": "auto-accepted", "id": request_id, "kind": kind, "device": self.device_info(device), **payload})
            reply()
            return

        timeout_id = GLib.timeout_add_seconds(self.timeout, self.expire_pending, request_id)
        self.pending[request_id] = {
            "kind": kind,
            "device": str(device),
            "reply": reply,
            "error": error,
            "timeout_id": timeout_id,
            "value_type": value_type,
        }

        self.emit(
            {
                "type": "request",
                "id": request_id,
                "kind": kind,
                "device": self.device_info(device),
                "timeout": self.timeout,
                **payload,
            }
        )

    def expire_pending(self, request_id):
        request = self.pending.pop(request_id, None)
        if request is None:
            return GLib.SOURCE_REMOVE

        request["error"](BluezCanceled("Pairing request timed out"))
        self.emit({"type": "request-expired", "id": request_id, "kind": request["kind"], "device": request["device"]})
        return GLib.SOURCE_REMOVE

    def resolve(self, request_id, action, value=None):
        request = self.pending.pop(request_id, None)
        if request is None:
            self.emit({"type": "error", "message": "Unknown request id", "id": request_id})
            return

        try:
            GLib.source_remove(request["timeout_id"])
        except Exception:
            pass

        if action not in ("accept", "confirm", "ok"):
            request["error"](BluezRejected("Rejected by user"))
            self.emit({"type": "rejected", "id": request_id, "kind": request["kind"], "device": request["device"]})
            return

        value_type = request["value_type"]
        if value_type == "pin":
            pin = str(value or "")
            if not 1 <= len(pin) <= 16:
                request["error"](BluezRejected("PIN must be 1-16 characters"))
                self.emit({"type": "error", "message": "PIN must be 1-16 characters", "id": request_id})
                return
            request["reply"](pin)
        elif value_type == "passkey":
            try:
                passkey = int(value)
            except (TypeError, ValueError):
                request["error"](BluezRejected("Passkey must be a number"))
                self.emit({"type": "error", "message": "Passkey must be a number", "id": request_id})
                return

            if passkey < 0 or passkey > 999999:
                request["error"](BluezRejected("Passkey must be between 0 and 999999"))
                self.emit({"type": "error", "message": "Passkey must be between 0 and 999999", "id": request_id})
                return

            request["reply"](dbus.UInt32(passkey))
        else:
            request["reply"]()

        self.emit({"type": "accepted", "id": request_id, "kind": request["kind"], "device": request["device"]})

    def authorize_if_known(self, kind, device, reply, **payload):
        info = self.device_info(device)
        if info.get("paired") or info.get("trusted"):
            self.emit({"type": "auto-accepted", "kind": kind, "device": info, **payload})
            reply()
            return True

        return False

    def handle_stdin(self, _source, _condition):
        line = sys.stdin.readline()
        if line == "":
            return GLib.SOURCE_REMOVE

        try:
            command = json.loads(line)
        except json.JSONDecodeError as err:
            self.emit({"type": "error", "message": f"Invalid JSON command: {err}"})
            return GLib.SOURCE_CONTINUE

        if command.get("type") == "quit":
            self.emit({"type": "stopping"})
            if self.shutdown is not None:
                GLib.idle_add(self.shutdown)
            return GLib.SOURCE_REMOVE

        request_id = command.get("id")
        action = command.get("action", "accept" if command.get("ok") else "reject")
        self.resolve(request_id, action, command.get("value"))
        return GLib.SOURCE_CONTINUE

    @dbus.service.method(AGENT_IFACE, in_signature="", out_signature="")
    def Release(self):
        self.emit({"type": "released"})

    @dbus.service.method(AGENT_IFACE, in_signature="o", out_signature="s", async_callbacks=("reply", "error"))
    def RequestPinCode(self, device, reply, error):
        self.add_pending("request-pincode", device, reply, error, value_type="pin")

    @dbus.service.method(AGENT_IFACE, in_signature="os", out_signature="")
    def DisplayPinCode(self, device, pincode):
        self.emit({"type": "display", "kind": "display-pincode", "device": self.device_info(device), "pincode": str(pincode)})

    @dbus.service.method(AGENT_IFACE, in_signature="o", out_signature="u", async_callbacks=("reply", "error"))
    def RequestPasskey(self, device, reply, error):
        self.add_pending("request-passkey", device, reply, error, value_type="passkey")

    @dbus.service.method(AGENT_IFACE, in_signature="ouq", out_signature="")
    def DisplayPasskey(self, device, passkey, entered):
        self.emit(
            {
                "type": "display",
                "kind": "display-passkey",
                "device": self.device_info(device),
                "passkey": f"{int(passkey):06d}",
                "entered": int(entered),
            }
        )

    @dbus.service.method(AGENT_IFACE, in_signature="ou", out_signature="", async_callbacks=("reply", "error"))
    def RequestConfirmation(self, device, passkey, reply, error):
        self.add_pending("request-confirmation", device, reply, error, passkey=f"{int(passkey):06d}")

    @dbus.service.method(AGENT_IFACE, in_signature="o", out_signature="", async_callbacks=("reply", "error"))
    def RequestAuthorization(self, device, reply, error):
        if self.authorize_if_known("request-authorization", device, reply):
            return

        self.add_pending("request-authorization", device, reply, error)

    @dbus.service.method(AGENT_IFACE, in_signature="os", out_signature="", async_callbacks=("reply", "error"))
    def AuthorizeService(self, device, service_uuid, reply, error):
        if self.authorize_if_known("authorize-service", device, reply, uuid=str(service_uuid)):
            return

        self.add_pending("authorize-service", device, reply, error, uuid=str(service_uuid))

    @dbus.service.method(AGENT_IFACE, in_signature="", out_signature="")
    def Cancel(self):
        for request_id, request in list(self.pending.items()):
            try:
                GLib.source_remove(request["timeout_id"])
            except Exception:
                pass
            self.pending.pop(request_id, None)
            self.emit({"type": "canceled", "id": request_id, "kind": request["kind"], "device": request["device"]})


def parse_args():
    parser = argparse.ArgumentParser(description="Small BlueZ pairing agent for Quickshell.")
    parser.add_argument("--path", default="/io/github/dartandr/QuickshellBluetoothAgent", help="D-Bus object path for the agent.")
    parser.add_argument(
        "--capability",
        default="KeyboardDisplay",
        choices=("DisplayOnly", "DisplayYesNo", "KeyboardOnly", "NoInputNoOutput", "KeyboardDisplay"),
        help="BlueZ IO capability to register.",
    )
    parser.add_argument("--timeout", type=int, default=90, help="Seconds before unanswered pairing requests are canceled.")
    parser.add_argument("--auto-accept", action="store_true", help="Accept confirmation/authorization requests without UI input.")
    return parser.parse_args()


def main():
    args = parse_args()
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)

    bus = dbus.SystemBus()
    agent = Agent(bus, args.path, args.timeout, args.auto_accept)
    manager_object = bus.get_object(BLUEZ_SERVICE, "/org/bluez")
    manager = dbus.Interface(manager_object, AGENT_MANAGER_IFACE)

    manager.RegisterAgent(dbus.ObjectPath(args.path), args.capability)
    manager.RequestDefaultAgent(dbus.ObjectPath(args.path))

    loop = GLib.MainLoop()

    def stop(_signum=None, _frame=None):
        try:
            manager.UnregisterAgent(dbus.ObjectPath(args.path))
        except dbus.DBusException:
            pass
        loop.quit()

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    agent.shutdown = stop
    GLib.io_add_watch(sys.stdin, GLib.IO_IN | GLib.IO_HUP, agent.handle_stdin)

    agent.emit({"type": "ready", "path": args.path, "capability": args.capability, "timeout": args.timeout})

    try:
        loop.run()
    finally:
        stop()


if __name__ == "__main__":
    main()
