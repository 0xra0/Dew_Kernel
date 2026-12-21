# Kernel config inputs

`build.sh` extracts the matching Kleaf config fragment from each release's `common-added-files.tar.gz` into the AOSP `common` checkout.

| Build profile | Tested vendor firmware | Kleaf fragment |
| --- | --- | --- |
| `hyperos4` | Global `OS4.0.8.0.XBNMIXM` | `arch/arm64/configs/stock-bakasu.config` |
| `hyperos3` | EEA `OS3.0.301.0.WBNEUXM` | `arch/arm64/configs/ksu.fragment` |

The HyperOS 4 profile uses the stock firmware config as its base. It keeps `CONFIG_ZRAM=m`, `CONFIG_ZSMALLOC=m`, and module version checks. Check the generated `.config` when changing these options. A matching kernel release string alone cannot establish compatibility with the shipped vendor modules. [Build guide](../docs/BUILD.md)

`dew.config` and `susfs.config` are historical 6.6.89 build inputs. They are kept for reference with the older ReSukiSU installer. [6.6.89 release](https://github.com/0xra0/Dew_Kernel/releases/tag/v6.6.89-20260527)
