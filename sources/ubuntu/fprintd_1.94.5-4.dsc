-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA512

Format: 3.0 (quilt)
Source: fprintd
Binary: fprintd, libpam-fprintd, fprintd-doc
Architecture: any all
Version: 1.94.5-4
Maintainer: FingerForce Team <fingerforce-devel@lists.alioth.debian.org>
Uploaders: Marco Trevisan <marco@ubuntu.com>
Homepage: https://www.freedesktop.org/wiki/Software/fprint/fprintd
Standards-Version: 4.7.0
Vcs-Browser: https://salsa.debian.org/debian/fprintd
Vcs-Git: https://salsa.debian.org/debian/fprintd.git
Build-Depends: debhelper-compat (= 13), dh-exec, libfprint-2-dev (>= 1:1.94.9), libglib2.0-dev (>= 2.64), libpam0g-dev, libpolkit-gobject-1-dev, libsystemd-dev (>= 235) [linux-any], meson (>= 0.50.0), python3, python3-cairo, python3-dbus, python3-dbusmock, python3-gi <!nocheck>, python3-pypamtest, libpam-wrapper, libxml2-utils <!nocheck>
Build-Depends-Indep: gtk-doc-tools <!nodoc>, xsltproc <!nodoc>
Package-List:
 fprintd deb misc optional arch=any
 fprintd-doc deb doc optional arch=all profile=!nodoc
 libpam-fprintd deb admin optional arch=any
Checksums-Sha1:
 e20a3b3d68f66499830d149fc13ffd2cbae4e1ba 661981 fprintd_1.94.5.orig.tar.bz2
 8dccaa00a0ae1ac4b83b72e881f5487be1b6beac 46660 fprintd_1.94.5-4.debian.tar.xz
Checksums-Sha256:
 597466f61fdd5bd1d8af4fe96d982eb07528d28e915200ad789279ed7d8dfb6d 661981 fprintd_1.94.5.orig.tar.bz2
 587669733ded75b811ed04d5afc82ea3741e060b47938da9d969477b2e83dc88 46660 fprintd_1.94.5-4.debian.tar.xz
Files:
 b5f12116acbfa0f05b6a5f8ebd687b19 661981 fprintd_1.94.5.orig.tar.bz2
 ca99362eaa59bf717b8d21a67cac0b3c 46660 fprintd_1.94.5-4.debian.tar.xz

-----BEGIN PGP SIGNATURE-----

iQIzBAEBCgAdFiEEQ7A+KDJsVM+i7GajQPZQZq18FtsFAmmLefoACgkQQPZQZq18
FtuOxg//aVb38kRACoB+8tezstDjOiHUPM1I9XvHBhLKaiZlb2bpe6SsUbYyqsUv
/JvcUIwap2/HYbkBCki9xi/G25KX96FdTGL9dbSZ55/zaWCY405PN7wde+vUYAT5
uIaMaia+jQ7aB8ilwLPqC1LazYQ9jNghnK+p5tsEa7OdRM9SNNiO68qsfM2DJPN1
Mo3WlBDsw3ql/dTZmd0qQma/OIiwwbRhuftFEIgjd4DXbBwHpjvDnkjPlx3oUtDW
yvn4tmIt869iLJKgEKiTXSrrFG3MvQO/1ybVYlYk/W+qkftlLvB0WX7w35Xuupyi
QUCJiHdtL3Q/r4xkY0JtHk8SeNRz5EfzMmDdIoaGl+3/s2ywsy1sWC4eIBCcw09/
oh/OLfyGIZdH4h8h2wJPESMtrh9QiXn/+ogfQA4L25q9l2peE7mBZRksz/xlEtIj
TR9FznpmcN8RyAmb+tzvS+MiMbDVDLosR9X3kj1FdGmajwxc5Eoa+QQMGIpug+y8
tn1arioA+OeMjppfm1kjrB6BUPuN60KR+2LSfMr1Z8JVCbeh9bjtmRU448dr8X+l
dmQM2GqYb728ybM+C+QtbswfIIOf3hQu0f7klM1/ZTtkJYk7OvQz4jCYS/f6UbON
b90R0pIL8TyRfajhYaWK32jSGP+LYKysCSWGKMxwkGZxXaCcqek=
=ajq7
-----END PGP SIGNATURE-----
