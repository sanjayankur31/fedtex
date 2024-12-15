#!/bin/bash

# Copyright 2023 Ankur Sinha
# Author: Ankur Sinha <sanjay DOT ankur AT gmail DOT com>
# File :  fedtex.sh
# Install Texlive dependencies for a LaTeX project on Fedora using dnf
#
# Note that this is a dumb parser, in the sense that it does not actually parse
# the LaTeX text to "understand" it. It simply uses regular expressions to
# extract patterns from the package commands. So, for example, it will *not*
# ignore LaTeX comments.  So, it may report an over approximation of the
# required packages.
#
# Uses commonly used Linux utilities: grep, sed, tr

VERSION="0.2"
REQUIREPACKAGES=""
USEPACKAGES=""

# steps:
# - enable multiline grepping
# - look for all strings with requirepackage[..]{..}
# - extract only the {...}
# - split any {package,package} into {package}{package}
# - filter out any empties: {}
# - extract only [0-9A-Za-z-_] (some options can have {,} etc. in them)
# - replace "{" with "tex(" and "}" with  ".sty)"
function fetchdeps() {
    if ! command -v grep &> /dev/null
    then
        echo "grep is not installed on this system"
        echo "exiting"
        exit -1
    fi
    if ! command -v sed &> /dev/null
    then
        echo "sed is not installed on this system"
        echo "exiting"
        exit -1
    fi
    if ! command -v tr &> /dev/null
    then
        echo "tr is not installed on this system"
        echo "exiting"
        exit -1
    fi

    REQUIREPACKAGES=$(grep -rhiIPzo "requirepackage(\[.*\])*{.*}" *.tex *.cls *.sty 2>/dev/null | grep -Pzo "\{.*?\}" | sed -e 's/,/}{/g' | grep -Pzo "\{[0-9A-Za-z-_]+\}" | sed -e "s/{/tex(/g" -e "s/}/.sty) /g" | tr '\n' ' ' | tr -d '\0')
    USEPACKAGES=$(grep -rhiIPzo "usepackage(\[.*\])*{.*}" *.tex *.cls *.sty 2>/dev/null | grep -Pzo "\{.*?\}" |  sed -e 's/,/}{/g' |  grep -Pzo "\{[0-9A-Za-z-_]+\}" | sed -e "s/{/tex(/g" -e "s/}/.sty) /g" | tr '\n' ' ' | tr -d '\0')

    if [ -n "$REQUIREPACKAGES" ] || [ -n "$USEPACKAGES" ]
    then
        echo "Following packages detected: $REQUIREPACKAGES $USEPACKAGES"
    else
        echo "No packages detected"
        exit 0
    fi
}

function installdeps() {
    if ! command -v dnf &> /dev/null
    then
        echo "dnf is not available on this system."
        echo "Exiting"
        exit -1
    fi

    sudo dnf install ${REQUIREPACKAGES} ${USEPACKAGES} --setopt=strict=0
}

function uninstalldeps() {
    if ! command -v dnf &> /dev/null
    then
        echo "dnf is not available on this system."
        echo "Exiting"
        exit -1
    fi

    sudo dnf remove ${REQUIREPACKAGES} ${USEPACKAGES} --setopt=strict=0 --setopt=optional_metadata_types=all
}

function usage() {
    echo "fedtex: Install required Texlive packages for a LaTeX project on Fedora"
    echo
    echo "Usage: fedtex [-divh]"
    echo
    echo "-d dry run, only print required packages"
    echo "-i also attempt to install packages"
    echo "-u uninstall packages"
    echo "-v print version"
    echo "-h print this help text and exit"
}

if [ $# -ne 1 ]
then
    usage
    exit 1
fi

# parse options
while getopts "diuvh" OPTION
do
    case $OPTION in
        d)
            fetchdeps
            exit 0
            ;;
        i)
            fetchdeps
            installdeps
            exit 0
            ;;
        u)
            fetchdeps
            uninstalldeps
            exit 0
            ;;
        v)
            echo "${VERSION}"
            exit 1
            ;;
        h)
            usage
            exit 1
            ;;
        ?)
            usage
            exit 1
            ;;
    esac
done
