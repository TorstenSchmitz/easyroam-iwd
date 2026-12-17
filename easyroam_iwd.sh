#!/bin/sh
extract_ascii_armor() {
	awk '/-----BEGIN/{a=1}/-----END/{print;a=0}a'
}

deps_check() {
	if ! type "openssl" >/dev/null 2>&1; then
		echo "openssl not found, install openssl" >&2
		exit 1
	fi
	if ! type "awk" >/dev/null 2>&1; then
		echo "awk not found, install awk" >&2
		exit 1
	fi
}

print_usage() {
	cat >&2 <<-EOF
	Usage: $0 FILE.p12 >eduroam.8021x
	EOF
	deps_check
}
if [ $# -ne 1 ]; then
	print_usage
	exit 0
fi
printf "%s" "private key export password: " >&2
read -r passphrase
if [ -z "$passphrase" ]; then
	passphrase=$(openssl rand -base64 24)
fi
deps_check

infile="$1"
if [ ! "${infile##*.}" = "p12" ]; then
	echo "${infile}not a .p12 file" >&2
	exit 1
fi
file=$(basename "$infile")

legacy="-legacy"
# extract data from pkcs12
CLIENT_CERT=$(openssl pkcs12 -in "$file" $legacy -clcerts -nokeys -passin pass: | extract_ascii_armor)
if [ -z "${CLIENT_CERT}" ]; then
	echo "Couldn't extract client certificate" >&2
	exit 1
fi

CLIENT_KEY=$(openssl pkcs12 $legacy -in "$file" -nocerts -passin pass: -passout pass:"$passphrase"| extract_ascii_armor )
if [ -z "${CLIENT_KEY}" ]; then
	echo "Couldn't extract client key" >&2
fi

CA_CERT=$(openssl pkcs12 -info -in "$file" $legacy -cacerts -nokeys -passin pass: 2>/dev/null| extract_ascii_armor)
if [ -z "${CA_CERT}" ]; then
	echo "Couldn't extract root CA file" >&2
	exit 1
fi

identity=$(printf "%s" "${CLIENT_CERT}" | openssl x509 -noout -subject | awk -F= '{print $NF}')
expiration=$(printf "%s" "${CLIENT_CERT}" | openssl x509 -noout -enddate -dateopt iso_8601 | awk -F= '{print $NF}' | date --rfc-email -f -)

cat <<EOF
# expires: ${expiration}
[Security]
EAP-Method=TLS
EAP-Identity=${identity}
EAP-TLS-CACert=embed:ca_cert
EAP-TLS-ClientCert=embed:client_cert
EAP-TLS-ClientKey=embed:client_key
EAP-TLS-ClientKeyPassphrase=${passphrase}

[Settings]
AutoConnect=true

[@pem@ca_cert]
${CA_CERT}
[@pem@client_cert]
${CLIENT_CERT}
[@pem@client_key]
${CLIENT_KEY}
EOF
