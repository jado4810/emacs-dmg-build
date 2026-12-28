emacs-dmg-build: DMG Package Builder of Gnu Emacs
=================================================

[![Emacs 31 Ready](https://img.shields.io/badge/Emacs31-Ready-green?style=flag&logo=gnuemacs&logoColor=white&labelColor=7F5AB6)](https://github.com/jado4810/emacs-dmg-build/releases/tag/31.1)
[![Emacs 30 Ready](https://img.shields.io/badge/Emacs30-Ready-green?style=flag&logo=gnuemacs&logoColor=white&labelColor=7F5AB6)](https://github.com/jado4810/emacs-dmg-build/releases/tag/30.2)
[![Emacs 29 Ready](https://img.shields.io/badge/Emacs29-Ready-green?style=flag&logo=gnuemacs&logoColor=white&labelColor=7F5AB6)](https://github.com/jado4810/emacs-dmg-build/releases/tag/29.4)
[![macOS27 Ready](https://img.shields.io/badge/macOS27-Ready-green?style=flat&logo=apple&logoColor=white&labelColor=black)](https://www.apple.com/macos/)

EN|[JA](./README-ja.md)

Overview
--------

A build script to make a dmg package of Gnu Emacs for macOS.
It will generate the universal binaries with Apple Silicon running macOS26 Tahoe or prior.

It works without any dependefncies on external libraries; supporting treesit available since Emacs29 with several language grammar rules, having GnuTLS runtimes for SSL/TLS connections, and handling images by standard ns GUI functions.

Applies some patches from [Emacs Plus](https://github.com/d12frosted/homebrew-emacs-plus).
Also, [inline patch](https://github.com/takaxp/ns-inline-patch) would be available useful for CJK environment.

And more, modern high resolution icons set delivered from [Emacs MacPort](https://github.com/jdtsmith/emacs-mac) is available.

How to build
------------

### 1\. Setup build environment

Edit the build script (`emacs-dmg-build.sh`) to modify the following variables near the top.

#### a. Version of Emacs

Set `EMACSVER` to the version to build.
The default value is the latest release version, but commented older ones or (if exists) beta, rc ones are also available.

Git head is not supported for now.

> [!NOTE]
>
> For sources other than Emacs, it uses the latest versions that have been verified to work.
> Also, now all sources including Emacs are downloaded automatically.

#### b. Path where site-lisp will be stored

Set `SITELISP` value to site-lisp path, where the lisps available system-wide will be stored.

The default value is `/Library/Application Support/Emacs/site-lisp`, and recommended such path outside the package.

#### c. Whether to activate the inline patch

To apply inline patch which Ishikawa Takaaki coordinates at https://github.com/takaxp/ns-inline-patch , set `USEINLINE` to `yes`.

Although, in recent versions of Emacsen, the inline (on the spot) input via OS-native input method is available, activate it if necessary because of some useful extentions, such as changing input modes with `toggle-input-method`, or hooks when changing input modes.

#### d. Whether to apply high resolution icons

To use high resolution icons by Emacs MacPort, set `USEHRICON` to `yes`.

If enabled, the images from those icons will be used for application icons and toolbar.

#### e. Whether to customize application icons

To customize application icons as you like, set `USEAPPICON` to `yes`.

It would be useful when using icons which the EmacsPlus project coordinates to be available in their build options.
If enabled, `Emacs.icns` and `document.icns` are preferred to those of Emacs MacPort.

#### f. Whether to customize splash images

To customize splash images as you like, set `USESPLASH` to `yes`.

If enabled, `splash.png`, `splash.xpm` and `splash.pbm` are overridden, and the default SVG splash image is disabled.

It seems that only PNG images are actually used in the macOS environment, but XPM or PBM images might be used in the environment with low color depth.

#### g. Language rules to be included

Set `TSGRAMMARS` to specify the list of languages and sources to be included in grammars for treesit.

It might be fine to leave it at the defaults.
However, please add items as required.

The format of each line is like below; to build at the subdirectory, specify the third element.
Specify url part as following:

* Git repository url
* Source archive url and its version in `url#version` form; assumes to fetch GitHub release assets
* Another language name; must be build in another subdirectory of single shared tree

``` bash
'language;url[;subdirectory]'
```

#### h. Target architectures

Set `ARCHES` as an array of target architectures names.
Defined `ARCHES=(arm64)` by default, to build the uni-arch binaries for Apple Silicon.
Set `ARCHES=(x86_64)` in Intel environments.

On Apple Silicon running macOS26 Tahoe or prior, set `ARCHES=(arm64 x86_64)` to build the universal binaries.
Or `ARCHES=(x86_64)` to cross-build the Intel binaries.

#### i. Number of cores to use on build

Set `CORES` to the number of parallel processes on build.
It will be an argument of `-j` option for make.

The default value is 4, and it works fine in the recent mac environments.

> [!NOTE]
>
> In the environment with more than 4 performance cores, it will reduce a little on build time to set it to the number of those cores.
> However, since over half of build time is spent in executing configure, it seems to be within the variability.

### 2\. Store custom images

When setting `USEAPPICON` or `USESPLASH` to `yes`, store corresponding images under `custom-images`.
It is not necessary to store all of image files since only the found files would be replaced.

* In the case of `USEAPPICON=yes` - `Emacs.icns` and `document.icns`
* In the case of `USESPLASH=yes` - `splash.png`, `splash.xpm` and `splash.pbm`

### 3\. Prepare the required tools

Install the tools required to build if not installed yet.
These would be used only when building and have no dependencies from the dmg package contents to be built.

#### a. Compiler sets (make, clang/gcc and ld)

Install the Xcode command line tools.

```console
$ xcode-select --install
```

#### b. Texinfo

Install it via homebrew and so on.

```console
$ brew install texinfo
```

#### c. Automake

Requires only if set `USEINLINE=yes`.
Install it via homebrew and so on.

```console
$ brew install automake
```

#### d. pkgconf

Requires for GnuTLS 3.8.9 or later.
Install it via homebrew and so on.

``` console
$ brew install pkgconf
```

#### e. GnuPG (optional)

If GnuPG exists, verifications of some downloaded sources available.
Install it via homebrew and so on.

```console
$ brew install gnupg
```

You can also use [GPG Suite](https://gpgtools.org/) or [MacGPG2](https://github.com/GPGTools/MacGPG2) and so on; it uses gpg and gpgv executable on the command line.

### 4\. Execute the build script

Execute the build script to create the dmg package under `build`.

First, if the sources has not yet been get, it retrieves necessary ones and store them under `sources`.

Next, it gets required sources of grammar rules for treesit.
It tries to update to the current version if already got; `-n` option available to disable updating.

```console
$ sh emacs-dmg-build.sh [-n]
```

The source packages are expanded under `build`.
You can delete them if not necessary.

Note
----

To use the included grammar of treesit, enable the corresponding treesit-compatible mode, which is usually named *lang*-ts-mode.

These modes are available as standard lisps except the mode for Perl.
To use perl-ts-mode, put the file distributed below into the directory in load-path and make the appropriate configurations.

* https://github.com/jado4810/perl-ts-mode

License
-------

The script and the patches under [patches/custom](./patches/custom) are provided under [CC0](./LICENSE.txt).

External patches under [patches/plus](./patches/plus), [patches/inline](./patches/inline), and icon resources under [icons](./icons) are provided under other licenses: refer to the LICENSE or README files under each directories for detail.

### Distributors of included resources

* Emacs Plus - https://github.com/d12frosted/homebrew-emacs-plus
* ns-inline-patch - https://github.com/takaxp/ns-inline-patch
* Emacs MacPort - https://github.com/jdtsmith/emacs-mac

### Distributors of each sources

* Gnu Emacs … https://www.gnu.org/software/emacs/download.html
* libtasn1 … https://www.gnu.org/software/libtasn1/
* Gnu GMP … https://gmplib.org/
* nettle … https://www.lysator.liu.se/~nisse/nettle/
* GnuTLS … https://gnutls.org/download.html
* tree-sitter … https://github.com/tree-sitter/tree-sitter/releases
* tree-sitter languages
    * Other than below … https://github.com/tree-sitter
    * Perl … https://github.com/tree-sitter-perl/tree-sitter-perl
