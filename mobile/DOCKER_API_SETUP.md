# Mobile App Docker Backend Setup

The mobile app connects to the backend API running in Docker. Use the correct `API_BASE_URL` in your `.env` file based on your platform:

## Platform-Specific URLs

### Android Emulator (Windows/Mac with Docker Desktop)
```
API_BASE_URL=http://10.0.2.2:8080
```
- The Android emulator cannot reach `localhost` on the host. Use `10.0.2.2` which maps to the host machine.

### Android Physical Device
```
API_BASE_URL=http://<YOUR_MACHINE_IP>:8080
```
- Replace `<YOUR_MACHINE_IP>` with your machine's IP on the LAN (e.g., `192.168.1.100`)
- The device must be on the same network as your machine
- Ensure port 8080 is accessible from your network

### iOS Simulator (macOS)
```
API_BASE_URL=http://host.docker.internal:8080
```
or
```
API_BASE_URL=http://localhost:8080
```

### Web/Flutter Web (Same Machine)
```
API_BASE_URL=http://localhost:8080
```

### Production
```
API_BASE_URL=https://your-api-domain.com
```

## Starting the Backend

```bash
docker-compose up
```

The backend will be available at `http://localhost:8080` on your machine.

## Verification

After updating `.env`, verify the connection:
1. Run the app on your target platform
2. Check the app logs for any network errors
3. Verify the backend is running: `docker ps`
4. Test the API directly from your machine: `curl http://localhost:8080/health`

## Notes

- The API URL must be accessible from your deployment platform
- If you changed the port in `docker-compose.yml`, update the `API_BASE_URL` accordingly
- Ensure firewall rules allow traffic on port 8080 (for physical devices)
- CORS headers should already be configured in the Go backend for cross-origin requests
