"""Minimal Source RCON client (the protocol Factorio's --rcon-port speaks)."""
import socket
import struct

AUTH, EXEC = 3, 2


class RconError(Exception):
    pass


class Rcon:
    def __init__(self, host, port, password, timeout=30):
        self.sock = socket.create_connection((host, port), timeout=timeout)
        self.next_id = 1
        rid = self._send(AUTH, password)
        got, _ = self._recv()
        if got == -1 or got != rid:
            # some servers send an empty RESPONSE_VALUE before the auth reply
            got, _ = self._recv()
            if got == -1:
                raise RconError("RCON authentication failed")

    def _send(self, kind, body):
        rid = self.next_id
        self.next_id += 1
        data = struct.pack("<ii", rid, kind) + body.encode("utf-8") + b"\x00\x00"
        self.sock.sendall(struct.pack("<i", len(data)) + data)
        return rid

    def _read(self, n):
        buf = b""
        while len(buf) < n:
            chunk = self.sock.recv(n - len(buf))
            if not chunk:
                raise RconError("RCON connection closed")
            buf += chunk
        return buf

    def _recv(self):
        (size,) = struct.unpack("<i", self._read(4))
        data = self._read(size)
        rid, _kind = struct.unpack("<ii", data[:8])
        return rid, data[8:-2].decode("utf-8", errors="replace")

    def command(self, text):
        self._send(EXEC, text)
        _, body = self._recv()
        return body

    def close(self):
        try:
            self.sock.close()
        except OSError:
            pass
