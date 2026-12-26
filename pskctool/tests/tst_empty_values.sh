#!/bin/sh

# tst_empty_values.sh - check that empty elements do not crash pskctool

# Copyright (C) 2026 GyuHyunJeon

# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.

# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.

# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.

PSKCTOOL=${PSKCTOOL:-../pskctool}
ns=urn:ietf:params:xml:ns:keyprov:pskc
tmp=tst_empty_values.tmp

check () {
    echo "<KeyContainer Version=\"1.0\" xmlns=\"$ns\"><KeyPackage>$2</KeyPackage></KeyContainer>" > $tmp
    $PSKCTOOL --info $tmp > /dev/null 2>&1
    rc=$?
    if test $rc -gt 128; then
	echo "FAIL: $1: exit status $rc"
	rm -f $tmp
	exit 1
    fi
}

for e in StartDate ExpiryDate; do
    check "DeviceInfo/$e" "<DeviceInfo><$e/></DeviceInfo>"
done
for e in StartDate ExpiryDate KeyUsage; do
    check "Policy/$e" "<Key Id=\"1\" Algorithm=\"x\"><Policy><$e/></Policy></Key>"
done

echo "PASS: no crash"

rm -f $tmp

exit 0
