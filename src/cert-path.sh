#!/dev/null
# SOURCE this file into your environment, maybe from .bashrc or .zshrc

C="$HOME/.certs/caci-zscaler-ca-bundle.pem"
# /bin/ls -l $C                 # debug, DO NOT enable this if sourced from .bashrc!

export SSL_CERT_FILE="$C"       # OpenSSL, cURL, Git, Ruby, and many CLI tools
export REQUESTS_CA_BUNDLE="$C"  # Python requests library
export CURL_CA_BUNDLE="$C"      # cURL and tools using libcurl
export NODE_EXTRA_CA_CERTS="$C" # Node.js and npm
export AWS_CA_BUNDLE="$C"       # AWS CLI and SDKs
export PIP_CERT="$C"            # Python pip

