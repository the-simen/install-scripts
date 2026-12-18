
# Configs installation scripts

---

## Cachyos (niri + noctalia-shell)

> [!IMPORTANT]
> cachyos with niri and noctalia required!

command to install my cachy configs 
```sh 
git clone https://github.com/the-simen/install-scripts/ ~/install-scripts/ && sudo chmod +x ~/install-scripts/cachyos/install.sh && ~/install-scripts/cachyos/install.sh
```
It will install some apps, my config folder, my tmux config and my NvChad config (neovim distribution)
It also installs Noctalia Greeter and enables greetd for the next boot. An existing display manager is disabled for future boots, not stopped during the current session.
To configure the greeter separately: `sudo bash ~/install-scripts/cachyos/setup-greeter.sh` (install `noctalia-greeter`, `greetd` and `gnome-keyring` first).
Install and update also configure greetd PAM to unlock GNOME Keyring with the
login password, including on machines where the greeter is already enabled.
To apply only this fix: `sudo bash ~/install-scripts/cachyos/setup-keyring.sh`,
then log out and log back in with your password. The login keyring password
must match the account password (change it in Seahorse if necessary).
Autologin/fingerprint-only login cannot unlock a password-encrypted keyring.

use this command if you want to modify application list, it will only clone the repo in ```$HOME/install-scripts```
```sh
git clone https://github.com/the-simen/install-scripts/ ~/install-scripts/ && sudo chmod +x ~/install-scripts/cachyos/install.sh
```

lists of apps are located in ```$HOME/install-scripts/cachyos/packages```

comand to update my cachy configs (.config and neovim) or use my ```Config manager```, you can find it in app list after installation
```sh
cd ~/install-scripts && git pull && sudo chmod +x ./cachyos/update.sh && ./cachyos/update.sh
```

---
