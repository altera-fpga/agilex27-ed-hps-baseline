# Overview of docker_linux

The Docker container support in the Yocto Linux framework enables users to launch
application containers using Docker. Docker images are lightweight, self-contained
bundles that can be launched as Linux containers.

This tree is the Agilex 27 (KM) port of the Agilex5e `docker_linux` design: a
dedicated sibling of `yocto_linux` with Docker Engine (Moby) and optional
pre-packed images in the root filesystem.

Using the base Yocto build system, this feature adds:

- *meta-filesystems* sub-layer from meta-openembedded
- *meta-virtualization* layer
- `docker-container-support` recipe (image fetch, first-boot load/start)
- `expand-root-partition` helper under `/root`
- OpenSSH server via image features

Build with: `kas build kas.yml:docker_enable.yml`, or `./build.sh sd`.
Docker support is **SD/MMC boot only**.

```
.
├── kas
│   ├── apps/
│   ├── bsp.yml
│   ├── gsrd/
│   ├── image/
│   ├── machine.yml
│   └── virtualization/
│       ├── Kconfig
│       ├── docker-images.cfg
│       └── docker-images-override.cfg.example
├── kas.yml
├── docker_enable.yml
├── Kconfig
├── meta-custom/
│   └── recipes-features/docker/
├── build.sh
├── kas_build.sh
└── README.md
```

## Default packed image

By default the build packs a single image into the root filesystem:

- `hello-world` from docker.io (`docker.io/library/hello-world:latest`)

It is loaded on first boot but not auto-started. On target:

```
$ docker run hello-world
```

Up to four images can be packed (Docker Hub, GCR, or `file:///…` tarballs).
Change the lists via `kas menu`, env vars **DOCKER_LIST_IMAGES** /
**DOCKER_LIST_RUN_ARGS**, or copy
`kas/virtualization/docker-images-override.cfg.example` to
`/tmp/docker-images-override.cfg`.

Credentials and proxies (when needed): **DOCKER_USERNAME**, **DOCKER_PASSWORD**,
`http_proxy`, `https_proxy`, `ftp_proxy`.

Useful checks on target:

```
$ systemctl status docker
$ docker --version
$ docker info
$ docker ps
$ docker images
$ docker run hello-world
```

## Build environment

Same host prerequisites as `yocto_linux` (Ubuntu 22.04+ recommended, bash as
`/bin/sh`, Yocto host packages, kas + kconfiglib in a venv). The build scripts
pin **kas==5.2** to match the KM Yocto tree.

### How to build

```bash
# From this directory
./build.sh sd

# Or via design Make (from baseline-a520)
# make software-docker_linux_sd-build-sw REVISION=<revision>
```

After the build, binaries are under `build/tmp/deploy/images/agilex27/`.

### Binaries (selected)

| Binary | Description |
|--------|-------------|
| Image | Linux kernel |
| kernel.itb | Kernel FIT image |
| socfpga_agilex27_socdk.dtb | Devkit DTB |
| gsrd-console-image-agilex27.rootfs.wic | SD/MMC disk image |
| console-image-minimal-agilex27.rootfs.tar.gz | Minimal console rootfs |
| gsrd-console-image-agilex27.rootfs.tar.gz | GSRD console rootfs |
| u-boot.itb / u-boot-spl-dtb.* | U-Boot |

### Simics

Use the design Simics Linux flow under `../simics/linux/` with the Docker
WIC/deploy directory, same as Yocto SD:

```bash
./runsimics.sh sdmmc ../../software/docker_linux/build/tmp/deploy/images/agilex27/
```

Then on target: `docker run hello-world`.

## KAS notes

`docker_enable.yml` is merged on the command line as an extender of `kas.yml`
(later settings override earlier ones). It pulls in meta-virtualization,
enables `DISTRO_FEATURES` virtualization, and installs `docker` plus
`docker-container-support`.

## Documentation

- [KAS](https://kas.readthedocs.io/en/latest/)
- [Yocto](https://docs.yoctoproject.org/)
