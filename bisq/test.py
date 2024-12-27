import socket
import json

# Connect to the Bisq JSON-RPC server
bisq_socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
bisq_socket.connect(('localhost', 9998))

# Prepare the JSON-RPC request
request = {
    "jsonrpc": "2.0",
    "method": "getVersion",
    "params": [],
    "id": 1
}

# Send the request
bisq_socket.sendall(json.dumps(request).encode('utf-8'))

# Receive the response
response = bisq_socket.recv(1024)
print(response)
