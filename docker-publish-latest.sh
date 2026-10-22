#!/bin/bash

# -----------------------------------------------------------------------------
# Apphold - Remote Software Telemetry
#
# @package     Apphold
# @author      A.Tselegidis <alextselegidis@gmail.com>
# @copyright   Copyright (c) Alex Tselegidis
# @license     https://opensource.org/licenses/GPL-3.0 - GPLv3
# @link        https://apphold.org
# -----------------------------------------------------------------------------

##
# Publish a docker image tag for an Apphold release.
#
# Usage:
#
#  ./docker-publish-latest.sh <version>
#
# Example:
#
#   ./docker-publish-latest.sh 1.5.0
#

DEFAULT_VERSION=1.0.0

VERSION="${1:-$DEFAULT_VERSION}"

docker buildx build --push --platform linux/amd64,linux/arm64 -t alextselegidis/apphold:latest --build-arg VERSION=${VERSION} .
