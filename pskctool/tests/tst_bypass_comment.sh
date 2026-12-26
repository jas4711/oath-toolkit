#!/bin/sh

# tst_bypass_comment.sh - check that pskctool uses the values that were signed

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

set -e

if test -f ../../libpskc/config.h; then
    grep '#define USE_XMLSEC 1' ../../libpskc/config.h > /dev/null \
	|| exit 77
fi

PSKCTOOL=${PSKCTOOL:-../pskctool}

if ! command -v openssl > /dev/null; then
    echo SKIP: Cannot find openssl tool
    exit 77
fi

rm -rf tst_bypass_comment.dir
mkdir tst_bypass_comment.dir
d=tst_bypass_comment.dir

cat<<EOF>$d/pskc.xml
<?xml version="1.0" encoding="UTF-8"?>
<KeyContainer Version="1.0" xmlns="urn:ietf:params:xml:ns:keyprov:pskc">
  <KeyPackage>
    <Key Id="12345678" Algorithm="urn:ietf:params:xml:ns:keyprov:pskc:hotp">
      <Data>
        <Secret>
          <PlainValue>MTIzNDU2Nzg5MDEyMzQ1Njc4OTA=</PlainValue>
        </Secret>
      </Data>
    </Key>
  </KeyPackage>
</KeyContainer>
EOF

openssl req -x509 -newkey rsa:2048 -nodes -keyout $d/key.pem -out $d/crt.pem \
	-days 3650 -subj "/CN=Trusted PSKC Signer" > /dev/null 2>&1

$PSKCTOOL --sign --sign-key $d/key.pem --sign-crt $d/crt.pem \
	  $d/pskc.xml > $d/signed.xml
$PSKCTOOL --info $d/signed.xml > $d/expected.txt

# None of these edits changes the canonical form that the signature covers.
sed 's,<PlainValue>,<PlainValue><!--QUJDREVGR0gK-->,' \
    $d/signed.xml > $d/comment-first.xml
sed 's,<PlainValue>MTIz,<PlainValue>MTIz<!-- -->,' \
    $d/signed.xml > $d/comment-inside.xml
sed 's,<PlainValue>MTIzNDU2,<PlainValue>MTIz<![CDATA[NDU2]]>,' \
    $d/signed.xml > $d/cdata.xml
sed -e 's,<KeyContainer ,<!DOCTYPE KeyContainer [<!ENTITY e "5678">]>&,' \
    -e 's,Id="12345678",Id="1234\&e;",' \
    $d/signed.xml > $d/entity.xml

# The signature does not cover the Signature element, wherever it is.
awk '{ s = s $0 "\n" }
END {
  i = index (s, "<Signature "); e = "</Signature>"; j = index (s, e) + length (e)
  sig = substr (s, i, j - i); s = substr (s, 1, i - 1) substr (s, j)
  v = "<PlainValue>MTIzNDU2"; k = index (s, v) + length (v)
  printf "%s%s%s", substr (s, 1, k - 1), sig, substr (s, k)
}' $d/signed.xml > $d/moved.xml

for f in comment-first comment-inside cdata entity moved; do
    if cmp -s $d/signed.xml $d/$f.xml; then
	echo "FAIL: $f: file was not modified"
	exit 1
    fi
    # Rejecting the file is fine, but if it is accepted then the values
    # have to be the signed ones.
    if test "$($PSKCTOOL --verify --verify-crt $d/crt.pem $d/$f.xml)" = OK \
	    && $PSKCTOOL --info $d/$f.xml > $d/$f.txt \
	    && ! diff $d/expected.txt $d/$f.txt; then
	echo "FAIL: $f: signature is valid but the values are not the signed ones"
	exit 1
    fi
done

echo "PASS: pskctool uses the signed values"

rm -rf tst_bypass_comment.dir

exit 0
