# embedlite-n950

A web browser for the Nokia **N950** and **N9** under [Maemo Leste](https://maemo-leste.github.io/):
Gecko ESR 153.6 as an embedded engine (EmbedLite, the engine of the Sailfish OS
browser) with **WebRender on the PowerVR SGX530** (OpenGL ES 2.0), under a
small Qt 5 / QML shell, "Browser (EmbedLite)" in the menu.

- hardware WebRender on OpenGL ES 2.0 (see [webrender-gles2](https://github.com/smatkovi/webrender-gles2)), the page drawn straight into the shell's window
- built with PGO from runs on the N950 itself and ThinLTO across C++ and Rust (layout about 2× faster)
- WebRender's shader programs come compiled for the SGX530 (otherwise the first page waits minutes)
- shell: address line (Ctrl+L), back/forward/reload, a button for Hildon's task switcher (▦, the N9 has no keyboard), and in the ⚙ panel switches for
  animations (off by default), ad blocking (host names, Peter Lowe's list), JavaScript per site and data saving on 2G

## Install

You need two packages from GitHub releases, and Leste with the N950/N9 kernel:

| Package | What | Where |
|---|---|---|
| `embedlite-n950_153.6.0-n950.7_armhf.deb` | the browser: engine, qtmozembed, shell, shader cache, ad block list | [releases of this repository](https://github.com/smatkovi/embedlite-n950/releases/latest) |
| `sgx-ddk-um-n950_1.17.4948957-n950.2_armhf.deb` | the SGX530 GPU user space for N950 and N9 (in place of Leste's ti343x one) | [n950-maemo-leste: sgx-ddk-um-n950 n950.2](https://github.com/smatkovi/n950-maemo-leste/releases/tag/sgx-ddk-um-n950-1.17.4948957-n950.2) |

Use the GPU user space **n950.2**, not n950.1: with n950.1 the GPU does not
start after `ldconfig`. Reboot after installing it.

The kernel with the GPU's kernel module is part of the Leste images:
N950 [leste-20261029](https://github.com/smatkovi/n950-maemo-leste/releases/tag/leste-20261029), N9 [leste-n9-20261116](https://github.com/smatkovi/n950-maemo-leste/releases/tag/leste-n9-20261116)
(the N9 image already has the GPU user space, this browser and Firefox).

As root, in this order:

```
apt install ./sgx-ddk-um-n950_1.17.4948957-n950.2_armhf.deb
apt install ./embedlite-n950_153.6.0-n950.7_armhf.deb
```

`apt install ./…` takes the other dependencies (Qt 5, EGL, …) from Leste's
own repositories. [firefox-n950](https://github.com/smatkovi/firefox-n950) is
the full Firefox for the same phones, installable next to this one.

## Sources

| Part | Repository |
|---|---|
| Gecko ESR 153.6 + EmbedLite + the N950 patches (WebRender ES 2.0, direct window, …) | [smatkovi/gecko-dev](https://github.com/smatkovi/gecko-dev/tree/n950-esr153.6), branch `n950-esr153.6` |
| qtmozembed, the Qt 5 binding and QML plugin | [smatkovi/qtmozembed](https://github.com/smatkovi/qtmozembed/tree/n950), branch `n950` |
| embedlite-components (JS components, ad blocker) | [smatkovi/embedlite-components](https://github.com/smatkovi/embedlite-components/tree/next153), branch `next153` |
| build, shell, PGO, packaging | this repository |

## Build

- `build.sh` with `mozconfig`: cross-builds the engine on an x86_64 PC against an
  armhf Leste/Devuan excalibur root (`SRC=<gecko-dev checkout>/gecko-dev SYSROOT=<armhf root> bash build.sh configure|build|install DESTDIR`); details in the script.
- `pgo/`: the PGO run (profile runtime for ARM, training on the phone, `bench.html`), see [pgo/README.md](pgo/README.md).
- `shell/`: the browser shell, built with qmake in the armhf chroot against qtmozembed.
- `gen-shader-cache.sh`: run on the phone after a new engine build, compiles every WebRender program on the SGX530.
- `make-debs.sh`: packs the .deb (`tools/mkdeb.sh`, no dpkg needed; `tools/debdeps.sh` computes Depends from the sysroot).

Before 2026-12-03 this lived in [n950-maemo-leste](https://github.com/smatkovi/n950-maemo-leste) under `browser/`;
the history came along. Releases n950.1–n950.6 are there.

## License

The scripts and the shell are MIT. The engine and qtmozembed keep their own licenses (MPL-2.0, LGPL-2.1) in their repositories.
