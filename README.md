# Generate iwd config from easyroam .p12 files.
### Typical usage:

    chmod +x easyroam_iwd.sh
    ./easyroam_iwd.sh your-easyrom-file.p12 >eduroam.8021x
    sudo mv eduroam.8021x /var/lib/iwd

#### Notes

Setting a passphrase for the client key will include it in plaintext
in the output file for convenience. Simply delete the line starting
with `EAP-TLS-ClientKeyPassphrase` if you wish to be asked for the
client key passphrase every time.
