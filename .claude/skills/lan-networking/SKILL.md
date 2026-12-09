---
name: lan-networking
description:
  Home LAN, router and public reachability of the sites hosted on tower. Use
  whenever a site on tower is unreachable from the LAN or from outside, or the
  task involves NAT hairpin, port forwarding, IPv6 or AAAA records, the Vodafone
  Station router's configuration or API, testing the external path, or giving a
  device a static LAN address.
---

# LAN Networking

**Home router:** Vodafone Station Arris CGA6444VF (`192.168.0.1`). WAN IP:
`91.64.99.245`. No NAT hairpin. Ports 80/443 are port-forwarded to tower
(`.10`).

**IPv6:** LAN clients reach tower's sites over IPv6, sidestepping the hairpin.
Router rules (Internet → IPv6 Host Exposure, by MAC) only apply after toggling
the router firewall off and on. The AAAA records at Namecheap are manual (its
dynamic DNS can't update them), so they go stale if the IPv6 prefix changes.

**DHCP pool:** `.50`–`.250`; static addresses go below it.

**Static LAN addresses:**

- `.10` tower (motherboard NIC, MAC `34:5a:60:e1:da:11`, static via
  NetworkManager in `modules/hosts/tower/configuration.nix`)
- `.20` tower's Shelly plug (static via `shelly-plug-configure`)

**Testing the public/external path:** run requests from daddy
(`ssh 51.91.29.38`), which reaches tower from outside over IPv4 and IPv6.

**Vodafone Station API** (for future automation): model CGA6444VF, PHP-based
REST at `/api/v1/`. All calls require `X-Requested-With: XMLHttpRequest`. Login
is a two-step PBKDF2 flow — see session transcript for details.
`api/v1/session/ menu` is the authenticated entry point; `api/v1/login_conf` is
unauthenticated.
