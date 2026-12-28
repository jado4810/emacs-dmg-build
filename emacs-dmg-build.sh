#!/bin/bash

# DMG Package Builder of Gnu Emacs
#
# Provided under CC0
# https://creativecommons.org/publicdomain/zero/1.0/

set -e -o pipefail

# CONFIGURATIONS start -----------------

# Emacs version
#EMACSVER=29.4
#EMACSVER=30.2
EMACSVER=31.1
#EMACSVER=31.2-rc2

# site-lisp path
SITELISP="/Library/Application Support/Emacs/site-lisp"

# Set 'yes' to apply ns-inline-patch
USEINLINE=yes

# Set 'yes' to use modern high resolution icons from Emacs MacPort
USEHRICON=yes

# Set 'yes' to customize application icons
USEAPPICON=no

# Set 'yes' to customize splash images
USESPLASH=no

# Target language grammars
TSGRAMMARS=(
  'bash;https://github.com/tree-sitter/tree-sitter-bash'
  'dockerfile;https://github.com/camdencheek/tree-sitter-dockerfile'
  'json;https://github.com/tree-sitter/tree-sitter-json'
  'yaml;https://github.com/tree-sitter-grammars/tree-sitter-yaml'
# Works with Emacs31.1 or later
  'c;https://github.com/tree-sitter/tree-sitter-c'
  'c-sharp;https://github.com/tree-sitter/tree-sitter-c-sharp'
  'cpp;https://github.com/tree-sitter/tree-sitter-cpp'
  'css;https://github.com/tree-sitter/tree-sitter-css'
  'go;https://github.com/tree-sitter/tree-sitter-go'
  'haskell;https://github.com/tree-sitter/tree-sitter-haskell'
  'html;https://github.com/tree-sitter/tree-sitter-html'
  'java;https://github.com/tree-sitter/tree-sitter-java'
  'javascript;https://github.com/tree-sitter/tree-sitter-javascript'
  'jsdoc;https://github.com/tree-sitter/tree-sitter-jsdoc'
  'ocaml;https://github.com/tree-sitter/tree-sitter-ocaml;grammars/ocaml'
  'ocaml-interface;ocaml;grammars/interface'
  'ocaml-type;ocaml;grammars/type'
  'php;https://github.com/tree-sitter/tree-sitter-php;php'
  'php_only;php;php_only'
  'python;https://github.com/tree-sitter/tree-sitter-python'
  'regex;https://github.com/tree-sitter/tree-sitter-regex'
  'ruby;https://github.com/tree-sitter/tree-sitter-ruby'
  'rust;https://github.com/tree-sitter/tree-sitter-rust'
  'scala;https://github.com/tree-sitter/tree-sitter-scala'
  'tsx;typescript;tsx'
  'typescript;https://github.com/tree-sitter/tree-sitter-typescript;typescript'
# Works with third-party ts compatible modes
# perl-ts-mode.el - https://github.com/jado4810/perl-ts-mode
  'perl;https://github.com/tree-sitter-perl/tree-sitter-perl/releases/download/v2.1.4/tree-sitter-perl.tar.gz#v2.1.4'
  'pod;https://github.com/tree-sitter-perl/tree-sitter-pod/releases/download/v1.1.0/tree-sitter-pod.tar.gz#v1.1.0'
)

# Target architectures
ARCHES=(arm64)

# Number of parallel processes on build
CORES=4

# CONFIGURATIONS end -----------------

SCRIPTDIR=$(cd $(dirname $0); echo $PWD)
SRCDIR=$SCRIPTDIR/sources
BUILDDIR=$SCRIPTDIR/build
PATCHDIR=$SCRIPTDIR/patches
HRICONDIR=$SCRIPTDIR/icons
IMAGEDIR=$SCRIPTDIR/custom-images

# Emacs download

case $EMACSVER in
*.*.*|*.*-rc*)
  EMACSURL=https://alpha.gnu.org/gnu/emacs/pretest/emacs-$EMACSVER.tar.xz
  ;;
*.*)
  EMACSURL=https://ftpmirror.gnu.org/emacs/emacs-$EMACSVER.tar.xz
  ;;
*)
  echo >&2 "Illegal emacs version"
  exit 1
  ;;
esac

# Required libraries versions and downloads

GNUKEYURL=https://ftp.gnu.org/gnu/gnu-keyring.gpg
GNUKEY=$SRCDIR/gnu-keyring.gpg

GTLKEYURL=https://www.gnutls.org/gnutls-release-keyring.gpg
GTLKEY=$SRCDIR/gnutls-keyring.gpg

LIBTASN1VER=4.21.0
LIBTASN1URL=https://ftpmirror.gnu.org/libtasn1/libtasn1-$LIBTASN1VER.tar.gz

GMPVER=6.3.0
GMPURL=https://ftpmirror.gnu.org/gmp/gmp-$GMPVER.tar.xz

NETTLEVER=4.0
NETTLEURL=https://ftpmirror.gnu.org/nettle/nettle-$NETTLEVER.tar.gz

GNUTLSVER=3.8.14
GNUTLSURL=https://www.gnupg.org/ftp/gcrypt/gnutls/v${GNUTLSVER%.*}/gnutls-$GNUTLSVER.tar.xz

TREESITVER=0.27.3
TREESITURL=https://github.com/tree-sitter/tree-sitter/archive/refs/tags/v$TREESITVER.tar.gz

# Sources

EMACSSRC=$SRCDIR/emacs-$EMACSVER
LIBTASN1SRC=$SRCDIR/libtasn1-$LIBTASN1VER
GMPSRC=$SRCDIR/gmp-$GMPVER
NETTLESRC=$SRCDIR/nettle-$NETTLEVER
GNUTLSSRC=$SRCDIR/gnutls-$GNUTLSVER
TREESITSRC=$SRCDIR/tree-sitter-$TREESITVER
GRAMMARSSRC=$SRCDIR/tree-sitter-grammars

case $EMACSVER in
*-rc*)
  EMACS=$BUILDDIR/emacs-${EMACSVER%-rc*}
  ;;
*)
  EMACS=$BUILDDIR/emacs-$EMACSVER
  ;;
esac
LIBTASN1=$BUILDDIR/libtasn1-$LIBTASN1VER
GMP=$BUILDDIR/gmp-$GMPVER
NETTLE=$BUILDDIR/nettle-$NETTLEVER
GNUTLS=$BUILDDIR/gnutls-$GNUTLSVER
TREESIT=$BUILDDIR/tree-sitter-$TREESITVER
GRAMMARS=$BUILDDIR/tree-sitter-grammars

# Directories

PKGROOT=$EMACS/pkgroot
APPROOT=/Applications
CTSROOT=$APPROOT/Emacs.app/Contents
PREFIX=$CTSROOT/Resources
EXEPREFIX=$CTSROOT/MacOS
LIBDIR=$EXEPREFIX/lib
GRAMMAR_LIBDIR=$EXEPREFIX/tree-sitter
BUILD_PREFIX=/build-opt
BUILD_INCLUDEDIR=$BUILD_PREFIX/include

LOGFILE=$SCRIPTDIR/build.log

# Options

if [ ${#ARCHES[@]} -gt 1 ]; then
  BUILD_MODE=universal
  ARCH_FLAGS=()
  for arch in ${ARCHES[@]}; do
    ARCH_FLAGS+=("-arch $arch")
  done
elif [ ! ${ARCHES[0]} = `arch` ]; then
  BUILD_MODE=cross
  ARCH_FLAGS=("-arch ${ARCHES[0]}")
else
  BUILD_MODE=
fi

EMACS_CFLAGS="-O2 -DFD_SETSIZE=10000 -DDARWIN_UNLIMITED_SELECT"
LIBTASN1_CFLAGS="-O2"
GMP_CFLAGS="-O2 -pedantic"
TREESIT_CFLAGS="-O3 -Wall"

BUILD_CFLAGS=-I$PKGROOT$BUILD_INCLUDEDIR
BUILD_LDFLAGS=-L$PKGROOT$LIBDIR
BUILD_PKG_CONFIG_PATH=$PKGROOT$BUILD_PREFIX/share/pkgconfig

NOFTRS=(x xpm jpeg tiff gif png rsvg webp lcms2 native-compilation)
NOFTR_FLAGS=()
for ftr in ${NOFTRS[@]}; do
  NOFTR_FLAGS+=("--without-$ftr")
done

# Patches

parse_versions () {
  major=(${1%%.*})
  rest=${1#*.}

  case $1 in
  *.*.*)
    minor=${rest%%.*}
    beta=${rest#*.}
    ;;
  *.*-rc*)
    minor=${rest%-rc*}
    beta=$((${rest#$minor-rc} - 100))
    ;;
  *.*)
    minor=$rest
    beta=0
    ;;
  *)
    echo >&2 "Illegal emacs version"
    exit 1
    ;;
  esac

  echo "$major $minor $beta"
}

comp_versions () {
  [ $1 -lt $4 ] && return 0
  [ $1 -gt $4 ] && return 1
  [ $2 -lt $5 ] && return 0
  [ $2 -gt $5 ] && return 1
  [ $3 -lt $6 ] && return 0
  return 1
}

find_patches () {
  topdir=$PATCHDIR/$1
  patchtype=${2:+-$2}

  target=(`parse_versions $EMACSVER`)

  patchdir=
  latest=()
  for dir in $topdir/*; do
    [ -d $dir ] || continue

    curr=(`parse_versions ${dir##*/}`)
    comp_versions "${target[@]}" "${curr[@]}" && continue

    if [ -n "$patchdir" ]; then
      comp_versions "${curr[@]}" "${latest[@]}" && continue
    fi

    patchdir=$dir
    latest=("${curr[@]}")
  done

  if [ -z "$patchdir" ]; then
    echo >&2 "No patches matching emacs-$EMACSVER found."
    exit 1
  fi

  for file in `cat $patchdir/.index$patchtype`; do
    [ "${file:0:1}" = "#" ] || echo $topdir/$file
  done
}

PATCHES=(`find_patches plus`)
[ "$USEINLINE" = "yes" ] && PATCHES+=(`find_patches inline`)
[ "$USEHRICON" = "yes" ] && PATCHES+=(`find_patches custom icons`)
[ "$USESPLASH" = "yes" ] && PATCHES+=(`find_patches custom splash`)

# Common operations

get_source () {
  url=$1
  src=$2.tar.${url##*.}
  verify=$3

  if [ ! -f $src ]; then
    echo "curl -qfL $url > $src"
    if ! curl -qfL $url > $src; then
      rm -f $src
      exit 1
    fi
  fi

  if [ -n "$verify" -a ! -f $src.sig ]; then
    if [ -z `which gpg` -o -z `which gpgv` ]; then
      echo >&2 "warning: gpg not installed, skip verifying"
      return
    fi

    echo "curl -qfL $url.sig > $src.sig"
    if ! curl -qfL $url.sig > $src.sig; then
      rm -f $src.sig
      exit 1
    fi

    case $verify in
    gnusig)
      if [ ! $GNUKEY -nt $LOGFILE ]; then
        echo "curl -qf $GNUKEYURL > $GNUKEY"
        if ! curl -qf $GNUKEYURL > $GNUKEY; then
          rm -f $GNUKEY
          exit 1
        fi
      fi

      echo "gpgv --keyring $GNUKEY $src.sig $src"
      if ! gpgv --keyring $GNUKEY $src.sig $src; then
        echo >&2 "verify failed: $src"
        rm -f $src $src.sig
        exit 1
      fi
      ;;

    gtlsig)
      if [ ! $GTLKEY -nt $LOGFILE ]; then
        echo "curl -qf $GTLKEYURL | gpg --dearmor > $GTLKEY"
        if ! curl -qf $GTLKEYURL | gpg --dearmor > $GTLKEY; then
          rm -f $GTLKEY
          exit 1
        fi
      fi

      echo "gpgv --keyring $GTLKEY $src.sig $src"
      if ! gpgv --keyring $GTLKEY $src.sig $src; then
        echo >&2 "verify failed: $src"
        rm -f $src $src.sig
        exit 1
      fi
      ;;

    *)
      echo >&2 "Illegal verify type"
      rm -f $src $src.sig
      exit 1
      ;;
    esac
  fi
}

do_extract_src () {
  src=$1

  if [ -f $src.tar.gz ]; then
    echo "tar zxpf $src.tar.gz"
    tar zxpf $src.tar.gz
  elif [ -f $src.tar.xz ]; then
    echo "tar Jxpf $src.tar.xz"
    tar Jxpf $src.tar.xz
  else
    echo >&2 "Illegal archive format"
    exit 1
  fi
}

extract_src () {
  src=$1
  dir=$2
  mode=$3

  # Delete old source directories
  if [ -d $dir ]; then
    echo "rm -rf $dir"
    rm -rf $dir
  fi
  for arch in ${ARCHES[@]}; do
    if [ -d ${dir}_$arch ]; then
      echo "rm -rf ${dir}_$arch"
      rm -rf ${dir}_$arch
    fi
  done

  if [ -z "$mode" ]; then
    do_extract_src $src
  else
    for arch in ${ARCHES[@]}; do
      do_extract_src $src
      echo "mv $dir ${dir}_$arch"
      mv $dir ${dir}_$arch
    done
  fi
}

make_install_arch () {
  arch=$1

  if [ $arch = ${ARCHES[0]} ]; then
    # Install under $PKGROOT only in the first time (to be the base tree)
    echo "make install DESTDIR=$PKGROOT"
    make install DESTDIR=$PKGROOT
  fi

  if [ "$BUILD_MODE" = "universal" ]; then
    # Install under trees for each architectures (to pick binaries)
    echo "make install DESTDIR=${PKGROOT}_$arch"
    make install DESTDIR=${PKGROOT}_$arch
  fi
}

gen_univ_binaries () {
  # List target files
  cd ${PKGROOT}_${ARCHES[0]}
  BINARY_FILES=()
  for file in `find . -type f -print`; do
    case `file -b --mime-type $file` in
    application/*binary*)
      BINARY_FILES+=(${file#./})
      ;;
    esac
  done

  for file in ${BINARY_FILES[@]}; do
    # Gather binary files among architectures into the universal binaries
    files=()
    for arch in ${ARCHES[@]}; do
      files+=(${PKGROOT}_$arch/$file)
    done

    echo "lipo -create ${files[@]} -output $PKGROOT/$file"
    lipo -create ${files[@]} -output $PKGROOT/$file
  done

  # Delete trees for each architectures
  for arch in ${ARCHES[@]}; do
    echo "rm -rf ${PKGROOT}_$arch"
    rm -rf ${PKGROOT}_$arch
  done
}

# Get sources -----------------

notfound=
for src in $EMACSSRC $LIBTASN1SRC $GMPSRC $NETTLESRC $GNUTLSSRC $TREESITSRC; do
  if [ -f $src.tar.gz ]; then
    continue
  elif [ -f $src.tar.xz ]; then
    continue
  else
    notfound=yes
    break
  fi
done

if [ -n "$notfound" ]; then
  echo
  echo "*************************************************"
  echo "**************** Getting sources ****************"
  echo "*************************************************"
  echo
  date +"%Y/%m/%d %T - Get" > $LOGFILE

  get_source $EMACSURL $EMACSSRC gnusig
  get_source $LIBTASN1URL $LIBTASN1SRC gnusig
  get_source $GMPURL $GMPSRC gnusig
  get_source $NETTLEURL $NETTLESRC gnusig
  get_source $GNUTLSURL $GNUTLSSRC gtlsig
  get_source $TREESITURL $TREESITSRC
fi

# Clone or pull tree-sitter grammars source repositories -----------------

if [ "$1" = "-n" -o "$1" = "--no-pull" ]; then

  for spec in ${TSGRAMMARS[@]}; do
    repo=${spec#*;}
    repo=${repo%%;*}
    name=${spec%%;*}

    case $repo in
    http*)
      if [ ! -d $GRAMMARSSRC/$name ]; then
        echo >&2 "tree-sitter grammar source for $name not found."
        exit 1
      fi
      ;;
    *)
      echo >&2 "Illegal repository spec"
      exit 1
      ;;
    esac
  done

else

  echo
  echo "**********************************************************************"
  echo "**************** Pulling tree-sitter grammars sources ****************"
  echo "**********************************************************************"
  echo
  date +"%Y/%m/%d %T - Pull" > $LOGFILE

  for spec in ${TSGRAMMARS[@]}; do
    repo=${spec#*;}
    repo=${repo%%;*}
    name=${spec%%;*}

    case $repo in
    http*#*)
      url=${repo%#*}
      tag=${repo##*#}

      if [ ! -f $GRAMMARSSRC/$name/$tag ]; then
        if [ -d $GRAMMARSSRC/$name ]; then
          echo "rm -rf $GRAMMARSSRC/$name"
          rm -rf $GRAMMARSSRC/$name
        fi
        echo "mkdir -p $GRAMMARSSRC/$name"
        mkdir -p $GRAMMARSSRC/$name
        echo "cd $GRAMMARSSRC/$name"
        cd $GRAMMARSSRC/$name

        case $url in
        *.tar.gz)
          sw=z
          ;;
        *.tar.bz2)
          sw=j
          ;;
        *.tar.xz)
          sw=J
          ;;
        *)
          echo >&2 "Illegal archive format"
          exit 1
          ;;
        esac
        echo "curl -qfL $url | tar ${sw}xf -"
        if ! curl -qfL $url | tar ${sw}xf -; then
          cd ..
          rm -rf $name
          exit 1
        fi

        echo "touch $GRAMMARSSRC/$name/$tag"
        touch $GRAMMARSSRC/$name/$tag
      fi
      ;;

    http*)
      if [ -d $GRAMMARSSRC/$name ]; then
        echo "cd $GRAMMARSSRC/$name"
        cd $GRAMMARSSRC/$name
        echo "git pull"
        if ! git pull; then
          exit 1
        fi
      else
        if [ ! -d $GRAMMARSSRC ]; then
          echo "mkdir $GRAMMARSSRC"
          mkdir $GRAMMARSSRC
        fi
        echo "cd $GRAMMARSSRC"
        cd $GRAMMARSSRC
        echo "git clone $repo $name"
        if ! git clone $repo $name; then
          rm -rf $name
          exit 1
        fi
      fi
      ;;
    esac
  done

fi

# Extract source archives -----------------

echo
echo "*******************************************"
echo "**************** Preparing ****************"
echo "*******************************************"
echo
date +"%Y/%m/%d %T - Prepare" > $LOGFILE

echo "cd $BUILDDIR"
cd $BUILDDIR

extract_src $EMACSSRC $EMACS

extract_src $LIBTASN1SRC $LIBTASN1

if [ "$BUILD_MODE" = "universal" ]; then
  extract_src $GMPSRC $GMP arch
  extract_src $NETTLESRC $NETTLE arch
  extract_src $GNUTLSSRC $GNUTLS arch
else
  extract_src $GMPSRC $GMP
  extract_src $NETTLESRC $NETTLE
  extract_src $GNUTLSSRC $GNUTLS
fi

extract_src $TREESITSRC $TREESIT

if [ -d $GRAMMARS ]; then
  echo "rm -rf $GRAMMARS"
  rm -rf $GRAMMARS
fi

echo "cp -rp $GRAMMARSSRC $GRAMMARS"
cp -rp $GRAMMARSSRC $GRAMMARS

# Build envs -----------------

PRODVER=$(sw_vers --productVersion)
PRODMAJVER=${PRODVER%%.*}

XCDDEV=/Applications/Xcode.app/Contents/Developer
CLIDEV=/Library/Developer/CommandLineTools
if [ -d $XCDDEV ]; then
  SDK=$XCDDEV/Platforms/MacOSX.platform/Developer/SDKs
elif [ -d $CLIDEV ]; then
  SDK=$CLIDEV/SDKs
else
  echo >&2 "Xcode command line tools not found."
  exit 1
fi

echo "export SDKROOT=$SDK/MacOSX$PRODMAJVER.sdk"
export SDKROOT=$SDK/MacOSX$PRODMAJVER.sdk

if [ ! -d $EMACS/.git ]; then
  # xxx Fake git with dummy repository to avoid extracting revision/branch
  #     (used for emacs-repository-version/branch) as those of this script
  echo "cd $EMACS"
  cd $EMACS
  echo "git init"
  git init
fi

# Build required libraries to include into the package -----------------

echo
echo "***************************************************"
echo "**************** Building libtasn1 ****************"
echo "***************************************************"
echo
date +"%Y/%m/%d %T - libtasn1" >> $LOGFILE

echo "cd $LIBTASN1"
cd $LIBTASN1

(
  echo
  echo "---- Entering subshell ----"
  echo
  if [ -n "$BUILD_MODE" ]; then
    echo "export CFLAGS=\"${ARCH_FLAGS[*]} $LIBTASN1_CFLAGS\""
    echo "export LDFLAGS=\"${ARCH_FLAGS[*]}\""
    export CFLAGS="${ARCH_FLAGS[*]} $LIBTASN1_CFLAGS"
    export LDFLAGS="${ARCH_FLAGS[*]}"
  else
    echo "export CFLAGS=\"$LIBTASN1_CFLAGS\""
    export CFLAGS="$LIBTASN1_CFLAGS"
  fi

  echo "./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR"
  ./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR

  echo
  echo "---- Exiting subshell ----"
  echo
)

# Adjust install_name to be relative to @rpath for bundled libraries
# xxx libtool requires absolute libdir, so "make libdir=@rpath" will not work
echo "sed -e '/-install_name/s/\\\\\\$rpath/@rpath/' -i '' libtool"
sed -e '/-install_name/s/\\\$rpath/@rpath/' -i '' libtool

echo "make -j$CORES"
make -j$CORES

echo "make install DESTDIR=$PKGROOT"
make install DESTDIR=$PKGROOT

echo
echo "**********************************************"
echo "**************** Building GMP ****************"
echo "**********************************************"

for arch in ${ARCHES[@]}; do
  if [ "$BUILD_MODE" = "universal" ]; then
    echo
    echo "================ Target arch: $arch ================"
    echo
    date +"%Y/%m/%d %T - GMP/$arch" >> $LOGFILE

    # Build by each architectures and concat, due to existence of assembly codes
    echo "cd ${GMP}_$arch"
    cd ${GMP}_$arch
  else
    echo
    date +"%Y/%m/%d %T - GMP" >> $LOGFILE

    echo "cd $GMP"
    cd $GMP
  fi

  (
    echo
    echo "---- Entering subshell ----"
    echo
    if [ -n "$BUILD_MODE" ]; then
      echo "export CFLAGS=\"-arch $arch $GMP_CFLAGS\""
      echo "export LDFLAGS=\"-arch $arch\""
      export CFLAGS="-arch $arch $GMP_CFLAGS"
      export LDFLAGS="-arch $arch"
    else
      echo "export CFLAGS=\"$GMP_CFLAGS\""
      export CFLAGS="$GMP_CFLAGS"
    fi

    if [ -n "$BUILD_MODE" ]; then
      echo "arch -$arch ./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR"
      arch -$arch ./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR
    else
      echo "./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR"
      ./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR
    fi

    echo
    echo "---- Exiting subshell ----"
    echo
  )

  # Adjust install_name to be relative to @rpath for bundled libraries
  # xxx libtool requires absolute libdir, so "make libdir=@rpath" will not work
  echo "sed -e '/-install_name/s/\\\\\\$rpath/@rpath/' -i '' libtool"
  sed -e '/-install_name/s/\\\$rpath/@rpath/' -i '' libtool

  echo "make -j$CORES"
  make -j$CORES

  if [ -n "$BUILD_MODE" ]; then
    echo "arch -$arch make check"
    arch -$arch make check
  else
    echo "make check"
    make check
  fi

  make_install_arch $arch
done

if [ "$BUILD_MODE" = "universal" ]; then
  echo
  echo "================ Creating universal binaries ================"
  echo
  date +"%Y/%m/%d %T - GMP/universal" >> $LOGFILE

  gen_univ_binaries
fi

echo
echo "*************************************************"
echo "**************** Building nettle ****************"
echo "*************************************************"

for arch in ${ARCHES[@]}; do
  if [ "$BUILD_MODE" = "universal" ]; then
    echo
    echo "================ Target arch: $arch ================"
    echo
    date +"%Y/%m/%d %T - nettle/$arch" >> $LOGFILE

    # Build by each architectures and concat, due to existence of assembly codes
    echo "cd ${NETTLE}_$arch"
    cd ${NETTLE}_$arch
  else
    echo
    date +"%Y/%m/%d %T - nettle" >> $LOGFILE

    echo "cd ${NETTLE}"
    cd ${NETTLE}
  fi

  # Bundles libraries are to be shown under lib while configuring nettle
  echo "ln -s $PKGROOT$LIBDIR/libgmp.* lib"
  ln -s $PKGROOT$LIBDIR/libgmp.* lib

  (
    echo
    echo "---- Entering subshell ----"
    echo
    if [ -n "$BUILD_MODE" ]; then
      echo "export CFLAGS=\"-arch $arch $BUILD_CFLAGS\""
      echo "export LDFLAGS=\"-arch $arch $BUILD_LDFLAGS -Wl,-rpath,@executable_path/lib\""
      export CFLAGS="-arch $arch $BUILD_CFLAGS"
      export LDFLAGS="-arch $arch $BUILD_LDFLAGS -Wl,-rpath,@executable_path/lib"
    else
      echo "export CFLAGS=\"$BUILD_CFLAGS\""
      echo "export LDFLAGS=\"$BUILD_LDFLAGS -Wl,-rpath,@executable_path/lib\""
      export CFLAGS="$BUILD_CFLAGS"
      export LDFLAGS="$BUILD_LDFLAGS -Wl,-rpath,@executable_path/lib"
    fi
    echo "export PKG_CONFIG_PATH=$BUILD_PKG_CONFIG_PATH"
    export PKG_CONFIG_PATH=$BUILD_PKG_CONFIG_PATH

    if [ -n "$BUILD_MODE" ]; then
      echo "arch -$arch ./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR --disable-static --disable-documentation"
      arch -$arch ./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR --disable-static --disable-documentation
    else
      echo "./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR --disable-static --disable-documentation"
      ./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR --disable-static --disable-documentation
    fi

    echo
    echo "---- Exiting subshell ----"
    echo
  )

  # Adjust install_name to be relative to @rpath for bundled libraries
  echo "make -j$CORES libdir=@rpath"
  make -j$CORES libdir=@rpath

  make_install_arch $arch
done

if [ "$BUILD_MODE" = "universal" ]; then
  echo
  echo "================ Creating universal binaries ================"
  echo
  date +"%Y/%m/%d %T - nettle/universal" >> $LOGFILE

  gen_univ_binaries
fi

echo
echo "*************************************************"
echo "**************** Building GnuTLS ****************"
echo "*************************************************"

for arch in ${ARCHES[@]}; do
  if [ "$BUILD_MODE" = "universal" ]; then
    echo
    echo "================ Target arch: $arch ================"
    echo
    date +"%Y/%m/%d %T - GnuTLS/$arch" >> $LOGFILE

    # Build by each architectures and concat, due to existence of assembly codes
    echo "cd ${GNUTLS}_$arch"
    cd ${GNUTLS}_$arch
  else
    echo
    date +"%Y/%m/%d %T - GnuTLS" >> $LOGFILE

    echo "cd ${GNUTLS}"
    cd ${GNUTLS}
  fi

  (
    echo
    echo "---- Entering subshell ----"
    echo
    if [ -n "$BUILD_MODE" ]; then
      echo "export CFLAGS=\"-arch $arch\""
      echo "export LDFLAGS=\"-arch $arch\""
      export CFLAGS="-arch $arch"
      export LDFLAGS="-arch $arch"
    fi
    echo "export GMP_CFLAGS=\"$BUILD_CFLAGS\""
    echo "export GMP_LIBS=\"$BUILD_LDFLAGS -lgmp\""
    echo "export LIBTASN1_CFLAGS=\"$BUILD_CFLAGS\""
    echo "export LIBTASN1_LIBS=\"$BUILD_LDFLAGS -ltasn1\""
    echo "export NETTLE_CFLAGS=\"$BUILD_CFLAGS\""
    echo "export NETTLE_LIBS=\"$BUILD_LDFLAGS -lnettle\""
    echo "export HOGWEED_CFLAGS=\"$BUILD_CFLAGS\""
    echo "export HOGWEED_LIBS=\"$BUILD_LDFLAGS -lhogweed\""
    echo "export PKG_CONFIG_PATH=$BUILD_PKG_CONFIG_PATH"
    export GMP_CFLAGS="$BUILD_CFLAGS"
    export GMP_LIBS="$BUILD_LDFLAGS -lgmp"
    export LIBTASN1_CFLAGS="$BUILD_CFLAGS"
    export LIBTASN1_LIBS="$BUILD_LDFLAGS -ltasn1"
    export NETTLE_CFLAGS="$BUILD_CFLAGS"
    export NETTLE_LIBS="$BUILD_LDFLAGS -lnettle"
    export HOGWEED_CFLAGS="$BUILD_CFLAGS"
    export HOGWEED_LIBS="$BUILD_LDFLAGS -lhogweed"
    export PKG_CONFIG_PATH=$BUILD_PKG_CONFIG_PATH

    if [ -n "$BUILD_MODE" ]; then
      echo "arch -$arch ./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR --with-included-unistring --without-p11-kit --without-zstd --without-brotli --disable-cxx --disable-static --disable-tools --disable-doc"
      arch -$arch ./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR --with-included-unistring --without-p11-kit --without-zstd --without-brotli --disable-cxx --disable-static --disable-tools --disable-doc
    else
      echo "./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR --with-included-unistring --without-p11-kit --without-zstd --without-brotli --disable-cxx --disable-static --disable-tools --disable-doc"
      ./configure --prefix=$BUILD_PREFIX --libdir=$LIBDIR --with-included-unistring --without-p11-kit --without-zstd --without-brotli --disable-cxx --disable-static --disable-tools --disable-doc
    fi

    echo
    echo "---- Exiting subshell ----"
    echo
  )

  # Adjust install_name to be relative to @rpath for bundled libraries
  # xxx libtool requires absolute libdir, so "make libdir=@rpath" will not work
  echo "sed -e '/-install_name/s/\\\\\\$rpath/@rpath/' -i '' libtool"
  sed -e '/-install_name/s/\\\$rpath/@rpath/' -i '' libtool

  echo "make -j$CORES"
  make -j$CORES

  make_install_arch $arch
done

if [ "$BUILD_MODE" = "universal" ]; then
  echo
  echo "================ Creating universal binaries ================"
  echo
  date +"%Y/%m/%d %T - GnuTLS/universal" >> $LOGFILE

  gen_univ_binaries
fi

echo
echo "******************************************************"
echo "**************** Building tree-sitter ****************"
echo "******************************************************"
echo
date +"%Y/%m/%d %T - tree-sitter" >> $LOGFILE

echo "cd $TREESIT"
cd $TREESIT

(
  echo
  echo "---- Entering subshell ----"
  echo
  if [ -n "$BUILD_MODE" ]; then
    echo "export CFLAGS=\"${ARCH_FLAGS[*]} $TREESIT_CFLAGS\""
    echo "export LDFLAGS=\"${ARCH_FLAGS[*]}\""
    export CFLAGS="${ARCH_FLAGS[*]} $TREESIT_CFLAGS"
    export LDFLAGS="${ARCH_FLAGS[*]}"
  else
    echo "export CFLAGS=\"$TREESIT_CFLAGS\""
    export CFLAGS="$TREESIT_CFLAGS"
  fi
  echo "export PREFIX=$BUILD_PREFIX"
  echo "export LIBDIR=$LIBDIR"
  export PREFIX=$BUILD_PREFIX
  export LIBDIR=$LIBDIR

  echo "make tree-sitter.pc"
  make tree-sitter.pc

  # Adjust install_name to be relative to @rpath for bundled libraries
  echo "make -j$CORES LIBDIR=@rpath"
  make -j$CORES LIBDIR=@rpath

  echo "make install DESTDIR=$PKGROOT"
  make install DESTDIR=$PKGROOT
  echo
  echo "---- Exiting subshell ----"
)

# Build builtin language grammar modules for tree-sitter -----------------

echo
echo "***************************************************************"
echo "**************** Building tree-sitter grammars ****************"
echo "***************************************************************"

for spec in ${TSGRAMMARS[@]}; do
  repo=${spec#*;}
  name=${spec%%;*}
  case $repo in
  *\;*)
    subdir=${repo#*;}
    repo=${repo%%;*}
    ;;
  *)
    subdir=
    ;;
  esac

  case $repo in
  http*)
    dir=$name
    ;;
  *)
    dir=$repo
    ;;
  esac

  echo
  echo "================ $name ================"
  echo
  date +"%Y/%m/%d %T - tree-sitter-grammar/$dir" >> $LOGFILE

  if [ -n "$subdir" ]; then
    echo "cd $GRAMMARS/$dir/$subdir"
    cd $GRAMMARS/$dir/$subdir
  else
    echo "cd $GRAMMARS/$dir"
    cd $GRAMMARS/$dir
  fi
  echo "make clean"
  make clean

  (
    echo
    echo "---- Entering subshell ----"
    echo
    if [ -n "$BUILD_MODE" ]; then
      echo "export CFLAGS=\"${ARCH_FLAGS[*]} $BUILD_CFLAGS\""
      echo "export LDFLAGS=\"${ARCH_FLAGS[*]} $BUILD_LDFLAGS\""
      export CFLAGS="${ARCH_FLAGS[*]} $BUILD_CFLAGS"
      export LDFLAGS="${ARCH_FLAGS[*]} $BUILD_LDFLAGS"
    else
      echo "export CFLAGS=\"$BUILD_CFLAGS\""
      echo "export LDFLAGS=\"$BUILD_LDFLAGS\""
      export CFLAGS="$BUILD_CFLAGS"
      export LDFLAGS="$BUILD_LDFLAGS"
    fi

    # xxx Avoid running tree-sitter cli
    if [ src/grammar.json -ot grammar.js ]; then
      echo "touch src/grammar.json"
      touch src/grammar.json
    fi
    if [ src/parser.c -ot src/grammar.json ]; then
      echo "touch src/parser.c"
      touch src/parser.c
    fi

    # Adjust install_name to be relative to @rpath for bundled libraries
    echo "make -j$CORES LIBDIR=@rpath SOEXTVER=dylib"
    make -j$CORES LIBDIR=@rpath SOEXTVER=dylib

    echo "install -d $PKGROOT$GRAMMAR_LIBDIR"
    install -d $PKGROOT$GRAMMAR_LIBDIR
    echo "install -m644 libtree-sitter-$name.dylib $PKGROOT$GRAMMAR_LIBDIR/libtree-sitter-$name.dylib"
    install -m644 libtree-sitter-$name.dylib $PKGROOT$GRAMMAR_LIBDIR/libtree-sitter-$name.dylib
    echo
    echo "---- Exiting subshell ----"
  )
done

# Build Emacs -----------------

echo
echo "************************************************"
echo "**************** Building Emacs ****************"
echo "************************************************"
echo
date +"%Y/%m/%d %T - Emacs" >> $LOGFILE

echo "cd $EMACS"
cd $EMACS

for patch in "${PATCHES[@]}"; do
  echo "cat $patch | patch -p1"
  cat $patch | patch -p1
done

if [ "$USEHRICON" = "yes" ]; then
  echo "cp -pf $HRICONDIR/toolbar/* etc/images"
  cp -pf $HRICONDIR/toolbar/* etc/images

  echo "cp -pf $HRICONDIR/app/* nextstep/Cocoa/Emacs.base/Contents/Resources"
  cp -pf $HRICONDIR/app/* nextstep/Cocoa/Emacs.base/Contents/Resources
fi

if [ "$USEAPPICON" = "yes" ]; then
  for file in Emacs.icns document.icns; do
    if [ -f $IMAGEDIR/$file ]; then
      echo "cp -pf $IMAGEDIR/$file nextstep/Cocoa/Emacs.base/Contents/Resources"
      cp -pf $IMAGEDIR/$file nextstep/Cocoa/Emacs.base/Contents/Resources
    fi
  done
fi

if [ "$USESPLASH" = "yes" ]; then
  for ext in png xpm pbm; do
    if [ -f $IMAGEDIR/splash.$ext ]; then
      echo "cp -pf $IMAGEDIR/splash.$ext etc/images"
      cp -pf $IMAGEDIR/splash.$ext etc/images
    fi
  done

  echo "rm -f etc/images/splash.svg"
  rm -f etc/images/splash.svg
fi

echo "rm -f etc/images/splash.bmp"
rm -f etc/images/splash.bmp

if [ "$USEINLINE" = "yes" ]; then
  echo "./autogen.sh"
  ./autogen.sh
fi

# archlibdir fix
#echo "sed -e 's/\${libexecdir}\\/emacs\\/\${version}\\/\${configuration}/\${libexecdir}/' -i '' configure Makefile.in"
#sed -e 's/${libexecdir}\/emacs\/${version}\/${configuration}/${libexecdir}/' -i '' configure Makefile.in

(
  echo
  echo "---- Entering subshell ----"
  echo
  # Set LC_RPATH to @executable_path/lib via LDFLAGS for bundled libraries
  if [ -n "$BUILD_MODE" ]; then
    echo "export CFLAGS=\"${ARCH_FLAGS[*]} $EMACS_CFLAGS\""
    echo "export LDFLAGS=\"${ARCH_FLAGS[*]} -Wl,-rpath,@executable_path/lib\""
    export CFLAGS="${ARCH_FLAGS[*]} $EMACS_CFLAGS"
    export LDFLAGS="${ARCH_FLAGS[*]} -Wl,-rpath,@executable_path/lib"
  else
    echo "export CFLAGS=\"$EMACS_CFLAGS\""
    echo "export LDFLAGS=\"-Wl,-rpath,@executable_path/lib\""
    export CFLAGS="$EMACS_CFLAGS"
    export LDFLAGS="-Wl,-rpath,@executable_path/lib"
  fi
  echo "export LIBGNUTLS_CFLAGS=\"$BUILD_CFLAGS\""
  echo "export LIBGNUTLS_LIBS=\"$BUILD_LDFLAGS -lgnutls\""
  echo "export TREE_SITTER_CFLAGS=\"$BUILD_CFLAGS\""
  echo "export TREE_SITTER_LIBS=\"$BUILD_LDFLAGS -ltreesit\""
  echo "export PKG_CONFIG_PATH=$BUILD_PKG_CONFIG_PATH"
  export LIBGNUTLS_CFLAGS="$BUILD_CFLAGS"
  export LIBGNUTLS_LIBS="$BUILD_LDFLAGS -lgnutls"
  export TREE_SITTER_CFLAGS="$BUILD_CFLAGS"
  export TREE_SITTER_LIBS="$BUILD_LDFLAGS -ltree-sitter"
  export PKG_CONFIG_PATH=$BUILD_PKG_CONFIG_PATH

  echo "./configure --with-ns --with-modules ${NOFTR_FLAGS[*]} --enable-locallisppath=\"$SITELISP\""
  ./configure --with-ns --with-modules ${NOFTR_FLAGS[*]} --enable-locallisppath="$SITELISP"
  echo
  echo "---- Exiting subshell ----"
  echo
)

# Bundles libraries are to be shown under src/lib while dumping emacs
echo "ln -s $PKGROOT$LIBDIR src/lib"
ln -s $PKGROOT$LIBDIR src/lib

echo "cp $PATCHDIR/custom/site-init.el lisp"
cp $PATCHDIR/custom/site-init.el lisp

echo "make -j$CORES"
make -j$CORES

echo "make install"
make install

#mkdir -p $PKGROOT$APPROOT
#cp -Rp mac/Emacs.app $PKGROOT$APPROOT

echo "tar cf - -C nextstep/Emacs.app/Contents . | tar xpf - -C $PKGROOT$CTSROOT"
tar cf - -C nextstep/Emacs.app/Contents . | tar xpf - -C $PKGROOT$CTSROOT

# duplicated binaries fix
#ln -sf bin/emacs $PKGROOT$EXEPREFIX/Emacs

#cp $PATCHDIR/site-start.el $PKGROOT$PREFIX/share/emacs/site-lisp

echo "cp -p $PATCHDIR/plus/LICENSE $PKGROOT$PREFIX/etc/LICENSE-homebrew-emacs-plus"
cp -p $PATCHDIR/plus/LICENSE $PKGROOT$PREFIX/etc/LICENSE-homebrew-emacs-plus

if [ "$USEINLINE" = "yes" ]; then
  echo "cp -p $PATCHDIR/inline/LICENSE $PKGROOT$PREFIX/etc/LICENSE-ns-inline-patch"
  cp -p $PATCHDIR/inline/LICENSE $PKGROOT$PREFIX/etc/LICENSE-ns-inline-patch
fi

if [ "$USEHRICON" = "yes" ]; then
  for file in README NEWS; do
    echo "cp -p $HRICONDIR/$file-hires-icons $PKGROOT$PREFIX/etc"
    cp -p $HRICONDIR/$file-hires-icons $PKGROOT$PREFIX/etc
  done
fi

# Move unnecessary pkgconfig
if [ ! -d $PKGROOT$BUILD_PREFIX/share ]; then
  echo "mkdir $PKGROOT$BUILD_PREFIX/share"
  mkdir $PKGROOT$BUILD_PREFIX/share
fi
echo "mv $PKGROOT$LIBDIR/pkgconfig $PKGROOT$BUILD_PREFIX/share"
mv $PKGROOT$LIBDIR/pkgconfig $PKGROOT$BUILD_PREFIX/share

# Remove library symlinks, static libraries and library stabs
dylibs=()
for file in $PKGROOT$LIBDIR/*; do
  if [ -L $file ]; then
    echo "rm -f $file"
    rm -f $file
  else
    case $file in
    *.a|*.la)
      echo "rm -f $file"
      rm -f $file
      ;;
    *.dylib)
      dylibs+=($file)
      ;;
    esac
  fi
done

# Adjust filenaes and permissions of libraries
for file in "${dylibs[@]}"; do
  iname=`otool -D $file | grep @rpath | uniq`
  ifile=$PKGROOT$LIBDIR/${iname#*/}
  if [ ! $file = $ifile ]; then
    echo "mv $file $ifile"
    mv $file $ifile
  fi
  if [ -x $ifile ]; then
    echo "chmod 644 $ifile"
    chmod 644 $ifile
  fi
done

echo
echo "************************************************"
echo "**************** Making Package ****************"
echo "************************************************"
echo
date +"%Y/%m/%d %T - Package" >> $LOGFILE

echo "ln -s $APPROOT $PKGROOT$APPROOT"
ln -s $APPROOT $PKGROOT$APPROOT

if which diskutil > /dev/null; then
  echo "diskutil image create from --format ULFO --volumeName Emacs $PKGROOT$APPROOT $BUILDDIR/Emacs-$EMACSVER.dmg"
  diskutil image create from --format ULFO --volumeName Emacs $PKGROOT$APPROOT $BUILDDIR/Emacs-$EMACSVER.dmg
else
  echo "hdiutil create -ov -fs APFS -format ULFO -volname Emacs -srcfolder $PKGROOT$APPROOT $BUILDDIR/Emacs-$EMACSVER.dmg"
  hdiutil create -ov -fs APFS -format ULFO -volname Emacs -srcfolder $PKGROOT$APPROOT $BUILDDIR/Emacs-$EMACSVER.dmg
fi

echo "xattr -c $BUILDDIR/Emacs-$EMACSVER.dmg"
xattr -c $BUILDDIR/Emacs-$EMACSVER.dmg

date +"%Y/%m/%d %T - Done" >> $LOGFILE
