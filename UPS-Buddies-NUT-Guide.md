# Using NUT with UPS Buddies

UPS Buddies v1.6.1 and later can monitor one UPS per widget through Network UPS Tools (NUT). The widget uses the `upsc` client to read an existing NUT server. The examples below use Kubuntu 26.04, NUT 2.8.4, and an APC Back-UPS connected over USB.

| Where the UPS is managed | What to install on the computer running the widget |
| --- | --- |
| A NAS or another computer already running NUT | The NUT client |
| This computer, and you want to monitor it through NUT | The NUT client and server |
| This computer, using UPower + USB | Use the default UPower / USB provider |

## Install the NUT client

Open **Configure UPS Buddies → Hardware** and select **Network UPS Tools (NUT)**. If `upsc` is missing, choose **Install NUT client…** where available. Konsole opens an interactive package installation. Review the proposed changes, then close Konsole when it finishes so the widget can check again.

On Kubuntu, Ubuntu, and Debian, you can also install it manually:

```bash
sudo apt update
sudo apt install nut-client
upsc -V
```

On other distributions, install the package that provides `upsc`. [NUT client manual](https://networkupstools.org/docs/man/upsc.html)

## Install and configure a local NUT server

Use these steps if the UPS USB data cable is connected to this computer. If your NAS or another computer already runs the NUT server, skip to [Switch from UPower + USB to NUT](#switch-from-upower--usb-to-nut).

1. Install the server on Kubuntu, Ubuntu, or Debian.

   ```bash
   sudo apt install nut-server
   ```

2. Open `sudoedit /etc/nut/nut.conf` and set the existing `MODE` line to:

   ```ini
   MODE=standalone
   ```

3. Open `sudoedit /etc/nut/ups.conf` and add a section for your UPS. This example uses the `usbhid-ups` driver for an APC USB HID model. Check the NUT compatibility list for other hardware. The section name `apc` is the UPS name you will enter in the widget. [NUT hardware compatibility list](https://networkupstools.org/stable-hcl.html)

   ```ini
   [apc]
       driver = usbhid-ups
       port = auto
       desc = "APC Back-UPS"
   ```

4. Leave the packaged loopback listener settings in `/etc/nut/upsd.conf` for access from this computer only. To register the configured driver, restart the enumerator, then restart the server.

   ```bash
   sudo systemctl restart nut-driver-enumerator.service
   sudo systemctl restart nut-server.service
   ```

5. Check that the server lists the UPS and can read its status.

   ```bash
   upsc -l localhost
   upsc apc@localhost ups.status
   ```

   The list should include `apc`. A status containing `OL` means the UPS is on mains power. If the driver briefly returns `WAIT`, retry after a few seconds. [NUT configuration guide](https://networkupstools.org/docs/user-manual.chunked/ar01s06.html)

The widget uses read-only telemetry. If you rely on KDE or UPower for automatic shutdown, verify that it still sees the UPS after starting NUT. The local NUT driver can claim the USB interface and make the UPS disappear from UPower. NUT shutdown management through `upsmon` requires separate configuration and testing.

## Start or stop the local NUT server

Once the driver has been registered, start the driver and server with:

```bash
sudo systemctl start nut-driver@apc.service nut-server.service
```

To stop them:

```bash
sudo systemctl stop nut-server.service nut-driver@apc.service
```

Replace `apc` with the section name from `ups.conf`. Other clients using this server will lose telemetry while it is stopped. These commands affect the current boot. If the NUT boot target, server and driver are enabled, they can start again after a reboot even when the widget uses UPower / USB. Check their boot configuration with:

```bash
systemctl is-enabled nut.target nut-server.service nut-driver@apc.service
```

## Switch from UPower + USB to NUT

1. Start the local NUT driver and server if you're switching to a local setup.
2. In **Configure UPS Buddies → Hardware**, choose **Network UPS Tools (NUT)**.
3. For a local server, use **localhost** and port **3493**. For a remote server, enter its hostname or IP address and configured port. Use a trusted LAN or VPN.
4. Choose **Discover UPS devices** and select your UPS, or enter its NUT name. Choose **Test connection**, then **Apply**.

## Switch from NUT to UPower + USB

The Hardware tab warns if UPower detects no UPS and the local NUT server responds on port 3493. The warning can also appear when NUT monitors a different device.

1. For a local NUT server using the same USB UPS, stop both the server and driver as shown above. A remote server can keep running.
2. If the local UPS is still missing, disconnect and reconnect **only its USB data cable**. Leave the power cables connected.
3. Run `upower -e` and look for a device path containing `/ups_`.
4. In **Configure UPS Buddies → Hardware**, choose **UPower / USB** and select **Apply**. Use **Check USB permissions** if you want to verify optional extended telemetry.

## Troubleshooting

| Message | What to check |
| --- | --- |
| **NUT client required** | Install the package that provides `upsc`, then use **Check for NUT client**. |
| **Connection refused** | Check the server address and port. With `localhost`, check whether `nut-server.service` is running. |
| **Driver not connected** | The server knows the UPS name but has no connection to the driver. Inspect the driver log below. |
| **Insufficient permissions** after installing the server | Reconnect only the UPS USB data cable to let the packaged NUT USB rule apply, then restart the driver. |
| **UPS not detected** after returning to UPower | Stop the NUT driver, reconnect only the USB data cable, and check `upower -e` again. |

For local driver and server messages:

```bash
sudo journalctl -u nut-driver@apc.service -u nut-server.service -n 50 --no-pager
```
