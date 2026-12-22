-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA512

Format: 3.0 (quilt)
Source: libfprint
Binary: libfprint-2-2, libfprint-2-dev, libfprint-2-doc, gir1.2-fprint-2.0, libfprint-2-tod1, libfprint-2-tod-dev, libfprint-2-tests
Architecture: any all
Version: 1:1.95.1+tod1-0ubuntu2
Maintainer: Ubuntu Developers <ubuntu-devel-discuss@lists.ubuntu.com>
Uploaders: Marco Trevisan <marco@ubuntu.com>
Homepage: https://www.freedesktop.org/wiki/Software/fprint/libfprint
Standards-Version: 4.7.0
Vcs-Browser: https://salsa.debian.org/ubuntu-dev-team/libfprint/tree/resolute
Vcs-Git: https://salsa.debian.org/ubuntu-dev-team/libfprint.git -b resolute
Testsuite: autopkgtest
Testsuite-Triggers: gnome-desktop-testing
Build-Depends: debhelper-compat (= 13), dh-sequence-gir, gir1.2-gobject-2.0-dev, gir1.2-gio-2.0-dev, gobject-introspection, gtk-doc-tools, libcairo-dev <!nocheck>, libglib2.0-dev, libgudev-1.0-dev, libgusb-dev, libpixman-1-dev, libssl-dev, meson, python3 <!nocheck>, python3-cairo <!nocheck>, python3-gi <!nocheck>, systemd-dev, umockdev <!nocheck>
Build-Depends-Indep: libglib2.0-doc <!nodoc>, libgusb-doc <!nodoc>
Package-List:
 gir1.2-fprint-2.0 deb introspection optional arch=any
 libfprint-2-2 deb libs optional arch=any
 libfprint-2-dev deb libdevel optional arch=any
 libfprint-2-doc deb doc optional arch=all
 libfprint-2-tests deb libs optional arch=any
 libfprint-2-tod-dev deb libdevel optional arch=any
 libfprint-2-tod1 deb libs optional arch=any
Checksums-Sha1:
 1c13a67b0f0552192e775efcfac76973b9d62b7f 9551424 libfprint_1.95.1+tod1.orig.tar.bz2
 3f54d32b51022fa323b50147004bcdb134a5764e 45744 libfprint_1.95.1+tod1-0ubuntu2.debian.tar.xz
Checksums-Sha256:
 b04c55ce1b1f0bcf97ca6e9e3dfbcad931ac2e8f87c29548c93d1aa69d9f6c60 9551424 libfprint_1.95.1+tod1.orig.tar.bz2
 3abf87b13fe2ca2d24d8a34f8087efa0e0da877890bdc62986e78f1566565688 45744 libfprint_1.95.1+tod1-0ubuntu2.debian.tar.xz
Files:
 995ad540d0e7223c9b15544430719650 9551424 libfprint_1.95.1+tod1.orig.tar.bz2
 b2330069a4a60dc98df487a5da8ed978 45744 libfprint_1.95.1+tod1-0ubuntu2.debian.tar.xz
Original-Maintainer: FingerForce Team <fingerforce-devel@lists.alioth.debian.org>

-----BEGIN PGP SIGNATURE-----

iQIzBAEBCgAdFiEEQ7A+KDJsVM+i7GajQPZQZq18FtsFAmpE7cEACgkQQPZQZq18
FtvH2Q/8CAwcegLHy1wynY02U/6hBIpd3vR6wxZxtd22G6SVVI7bdoeC895ij9WM
G650ShX4wmPzn3loy/ng78Mx1RzeR8JNMA8e1HnvSmQsDuSopAjjlCPIln9sJ0tB
Vg1cHqtHX8QsKKTMwV9yNDjzyJ+yMytZ+E0wn72pqzRa7MOIPM8LPRaePxfswvaa
lrx3s8xGE/uHE8j26KjLG1HdVgR7xiYSuN4E5+NR7TRMnND7T66sA5BuWuOQEHT2
aoLvHAxqMUHpL2Mkh/4qbs5us+wdBXCMirU0JwNl3sPgzn4p1OLQC80Web2LZeFJ
e6F27zvi7/NRTeHHphdv1Ib8RUe4h4qI6tme+RoOQ+vE/H3Rn60mYdo/ff0hJnj5
hVnZTG7uSxA1p+ZgIfNNQvs0xriNyoCqstGPGdLK8zmZujbUg4HOML1RRaVtes+x
LyHFjzu9dWbcjrqHusCtbXQdHJcFuzi2TaWzd+q85lzfhHA9cV+3lvvHTK4iHIoW
o5fL4WtT5zmiQQtSofmpN1WPeT4Z9nL5G+EjxvUvQtrJPnEFQVZDJk9jakQ9x8qC
5+rQfprEnLTSrZi8vw6Li4o49iG0/M8d61acAmsLK09OCVIWkdth6xyZAIDl3/iR
gQjfuMVEDLyI/C1UhDWJdsezyVoWSA6mEGTVemyIgxTtDytGGGI=
=cDH5
-----END PGP SIGNATURE-----
