# Throwaway server for P0-01: accepts one charger, answers it and logs every frame.
# Not the gateway. Standard library only.
require "socket"
require "digest/sha1"
require "json"
require "time"

PASSWORD_HEX = ENV.fetch("CHARGER_KEY")
$stdout.sync = true

def log(entry)
  puts JSON.generate({ at: Time.now.utc.iso8601(3) }.merge(entry))
end

def read_frame(io)
  head = io.read(2) or return
  first, second = head.bytes
  length = second & 0x7f
  length = io.read(2).unpack1("n") if length == 126
  length = io.read(8).unpack1("Q>") if length == 127
  mask = (second & 0x80).zero? ? nil : io.read(4).bytes
  data = io.read(length).to_s.bytes
  data = data.each_with_index.map { |byte, i| byte ^ mask[i % 4] } if mask
  [ first & 0x0f, data.pack("C*").force_encoding("UTF-8") ]
end

def write_text(io, text)
  size = text.bytesize
  header = size < 126 ? [ 0x81, size ].pack("CC") : [ 0x81, 126, size ].pack("CCn")
  io.write(header + text.b)
end

def reply_for(action)
  now = Time.now.utc.iso8601
  case action
  when "BootNotification" then { status: "Accepted", currentTime: now, interval: 20 }
  when "Heartbeat" then { currentTime: now }
  when "Authorize" then { idTagInfo: { status: "Accepted" } }
  when "StartTransaction" then { transactionId: 57, idTagInfo: { status: "Accepted" } }
  else {}
  end
end

# Returns true when the charger may connect.
def handshake(io)
  request = io.gets.to_s.strip
  headers = {}
  while (line = io.gets) && line != "\r\n"
    name, value = line.split(":", 2)
    headers[name.downcase] = value.strip
  end

  user, password = headers["authorization"].to_s.delete_prefix("Basic ").unpack1("m").to_s.b.split(":", 2)
  form = if password == PASSWORD_HEX then "hex text"
  elsif password == [ PASSWORD_HEX ].pack("H*") then "decoded bytes"
  end
  shown = headers.merge("authorization" => "Basic <redacted>")
  log(event: "handshake", request: request, headers: shown, username: user, password_sent_as: form)

  unless form
    io.write("HTTP/1.1 401 Unauthorized\r\nContent-Length: 0\r\n\r\n")
    return false
  end

  accept = [ Digest::SHA1.digest("#{headers['sec-websocket-key']}258EAFA5-E914-47DA-95CA-C5AB0DC85B11") ].pack("m0")
  io.write("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n" \
           "Sec-WebSocket-Accept: #{accept}\r\nSec-WebSocket-Protocol: ocpp1.6\r\n\r\n")
  true
end

server = TCPServer.new("0.0.0.0", 9000)
loop do
  io = server.accept
  if handshake(io)
    while (frame = read_frame(io))
      opcode, text = frame
      break if opcode == 8
      next unless opcode == 1

      message = JSON.parse(text)
      log(dir: "in", frame: message)
      type, id, action = message
      next unless type == 2

      answer = [ 3, id, reply_for(action) ]
      write_text(io, JSON.generate(answer))
      log(dir: "out", frame: answer)
    end
    log(event: "closed")
  end
  io.close
end
