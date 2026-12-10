#!/bin/bash
# sslfmt - identify the format of a key or cert file
ME="$(basename $0)"  # e.g. sslfmt.sh

#OSSL=...path to real openssl...
SEP="----------"

#--------------------------------------------------------------------------------
# given filename of certificate file, identify precise file format
sslcert() {
    # [ "$DBG" ] && \
    echo 'File: "'$FIL'"'

    while true; do

        # Certificate tests

        # test 1
        printf -- "$SEP\ntest 1\n" &>$TMP
        [ "$DBG" ] && \
        echo 'openssl x509 -in "'$FIL'" -noout '$TXT
              openssl x509 -in "$FIL" -noout $TXT &>$TMP; rc=$?
        if [ $rc -eq 0 ]; then
            echo 'Type: PEM (X.509)'
            echo 'Desc: Standard Base64-encoded certificate (.pem, .crt, .cer)'
            break
        fi

        # test 2
        printf -- "$SEP\ntest 2\n" &>$TMP
        [ "$DBG" ] && \
        echo 'openssl x509 -inform DER -in "'$FIL'" -noout '$TXT
              openssl x509 -inform DER -in "$FIL" -noout $TXT &>$TMP; rc=$?
        if [ $rc -eq 0 ]; then
            echo 'Type: DER (Binary X.509)'
            echo 'Desc: Binary-encoded single certificate (often .der or .cer)'
            break
        fi

        # test 3
        printf -- "$SEP\ntest 3\n" &>$TMP
        [ "$DBG" ] && \
        echo 'openssl pkcs12 -info -in "'$FIL'" -noout'
              openssl pkcs12 -info -in "$FIL" -noout &>$TMP; rc=$?
        if [ $rc -eq 0 ]; then
            echo 'Type: PKCS#12/PFX'
            echo 'Desc: Password-protected binary bundle containing a certificate and private key (.p12, .pfx)'
            break
        fi

        # test 4
        printf -- "$SEP\ntest 4\n" &>$TMP
        [ "$DBG" ] && \
        echo 'openssl pkcs7 -print_certs -in "'$FIL'" -noout'
              openssl pkcs7 -print_certs -in "$FIL" -noout &>$TMP; rc=$?
        if [ $rc -eq 0 ]; then
            echo 'Type: PKCS#7 (PEM)'
            echo 'Desc: Base64 certificate chain bundle without a private key (.p7b, .p7c)'
            break
        fi

        # test 5
        printf -- "$SEP\ntest 5\n" &>$TMP
        [ "$DBG" ] && \
        echo 'openssl pkcs7 -inform DER -print_certs -in "'$FIL'" -noout'
              openssl pkcs7 -inform DER -print_certs -in "$FIL" -noout &>$TMP; rc=$?
        if [ $rc -eq 0 ]; then
            echo 'Type: PKCS#7 (DER)'
            echo 'Desc: Binary certificate chain bundle without a private key'
            break
        fi

        # test 6
        printf -- "$SEP\ntest 6\n" &>$TMP
        [ "$DBG" ] && \
        echo 'openssl req -in "'$FIL'" -noout' $TXT
              openssl req -in "$FIL" -noout $TXT &>$TMP; rc=$?
        if [ $rc -eq 0 ]; then
            echo 'Type: CSR (PEM)'
            echo 'Desc: Certificate Signing Request (.csr)'
            break
        fi

        # Key tests

        # HEAD=$(head -1 "$FIL")  # don't do it; this is trouble if binary key format
        # file -bL --mime-encoding "$FIL" # output: binary or us-ascii or other

        # test 7
        #if [[ "$HEAD" =~ "PUBLIC KEY" ]]; then
            printf -- "$SEP\ntest 7\n" &>$TMP
            [ "$DBG" ] && \
            echo 'openssl pkey -pubin -inform PEM -in "'$FIL'" -noout' $TXT
                  openssl pkey -pubin -inform PEM -in "$FIL" -noout $TXT &>$TMP; rc=$?
            if [ $rc -eq 0 ]; then
                echo 'Type: Public Key (PEM)'
                echo 'Desc: Standard Base64-encoded public key (.pem, .pub)'
                break
            fi
        #fi

        # test 8
        #if [[ "$HEAD" =~ "PUBLIC KEY" ]]; then
            printf -- "$SEP\ntest 8\n" &>$TMP
            [ "$DBG" ] && \
            echo 'openssl pkey -pubin -inform DER -in "'$FIL'" -noout' $TXT
                  openssl pkey -pubin -inform DER -in "$FIL" -noout $TXT &>$TMP; rc=$?
            if [ $rc -eq 0 ]; then
                echo 'Type: Public Key (DER)'
                echo 'Desc: Binary public key (.der, .pub)'
                break
            fi
        #fi

        # test 9
        #if [[ "$HEAD" =~ "PUBLIC KEY" ]]; then
            printf -- "$SEP\ntest 9\n" &>$TMP
            [ "$DBG" ] && \
            echo 'openssl rsa -RSAPublicKey_in -inform PEM -in "'$FIL'" -noout' $TXT
                  openssl rsa -RSAPublicKey_in -inform PEM -in "$FIL" -noout $TXT &>$TMP; rc=$?
            if [ $rc -eq 0 ]; then
                echo 'Type: RSA Public Key (PEM)'
                echo 'Desc: Base64-encoded Legacy RSA format PKCS#1 (.pem, .pub)'
                break
            fi
        #fi

        # test 10
        #if [[ "$HEAD" =~ "PUBLIC KEY" ]]; then
            printf -- "$SEP\ntest 10\n" &>$TMP
            [ "$DBG" ] && \
            echo 'openssl rsa -RSAPublicKey_in -inform DER -in "'$FIL'" -noout' $TXT
                  openssl rsa -RSAPublicKey_in -inform DER -in "$FIL" -noout $TXT &>$TMP; rc=$?
            if [ $rc -eq 0 ]; then
                echo 'Type: RSA Public Key (DER)'
                echo 'Desc: Binary Legacy RSA format PKCS#1 (.der, .pub)'
                break
            fi
        #fi

        # TO-DO add two equiv RSA PRIV key tests, PEM & DER

        # TO-DO add tests for:
        # .p12 / .pfx — PKCS#12 Archives, encrypted binary containers that bundle a private key, public certificate, and intermediate CA chain
        # .p7b / .p7c — PKCS#7 Bundles, Base64 or binary containers used to distribute public certificates and intermediate chains without the private key.
        # .crl — Certificate Revocation List

        # test if any type of valid public key
        # openssl pkey -pubin -in public.pem -noout && echo "Valid public key"

        # no test matched file type
        printf -- "$SEP\n" &>$TMP
        echo 'Type: Not identified'
        echo 'Type: n/a'
        break

    done # while
} # sslcert

#--------------------------------------------------------------------------------
# fetch key banner line, identify only certificate vs public key vs private key
# and dispatch appropriate function to find specific type
# NOTE: This only works for files in text base64 format, not binary file format
sslid() {
    HEAD=$(head -1 "$FIL")

    if [[ "$HEAD" =~ CERTIFICATE ]]; then
        # "-----BEGIN CERTIFICATE-----"
        echo "$HEAD"
        #sslcert "$@"

    elif [[ "$HEAD" =~ "PUBLIC KEY" ]]; then
        # "-----BEGIN PUBLIC KEY-----"
        echo "$HEAD"
        #sslpubkey "$@"

    elif [[ "$HEAD" =~ "PRIVATE KEY" ]]; then
        # "-----BEGIN PRIVATE KEY-----"
        echo "$HEAD"
        #sslpubkey "$@"

    fi

} # sslid

#--------------------------------------------------------------------------------
# main - process each file
do_main() {

CNT=$#                                   # number of files
TXT=""                                   # do not print full details
DBG=""                                   # -d for debug output
if [ "$1" == "-d" ]; then
    DBG="y"
    TXT="-text"
    shift
fi

if [ "$DBG" ]; then
    TMP="/dev/stdout"                    # working output to console
else
    TMP="/var/tmp/$ME.tmp.$RANDOM"       # working output to junk file
    /bin/rm -f /var/tmp/$ME.tmp.*        # remove any old temp files
fi

# the "$@" format is essential to preserve filenames with spaces as one argument.
for FIL in "$@"; do                      # process each argument
    [ $CNT -gt 1 ] && echo "${SEP}${SEP}${SEP}"
    sslcert
done

} # do_main

#--------------------------------------------------------------------------------
do_main "$@"

