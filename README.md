# Claude Cowork Wrapper

Windows launcher wrapper for Claude Desktop that preflights and repairs the Cowork VM service before opening the app.

## What It Does

- Detects when `CoworkVMService` is stopped but `cowork-svc.exe` is still alive.
- Shows current Cowork service state.
- Relaunches itself elevated only when a repair is needed.
- Stops `claude.exe`, kills stuck `cowork-svc.exe`, restarts `CoworkVMService`, and then launches Claude Desktop.

## Files

- `claude-cowork-wrapper.ps1`: main repair and launch logic
- `claude-cowork-wrapper.cmd`: simple Windows launcher shim

## Usage

Normal launch:

```cmd
claude-cowork-wrapper.cmd
```

Status only:

```cmd
claude-cowork-wrapper.cmd -StatusOnly
```

Repair only:

```cmd
claude-cowork-wrapper.cmd -RepairOnly
```

## Notes

This is a workaround for Cowork startup failures on Windows where Claude Desktop cannot connect to `\\.\pipe\cowork-vm-service` because the Cowork service is stuck or the named pipe is left in a bad state.
