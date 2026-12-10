# display example of xterm-256color
for i in {0..255}; do
    printf "\x1b[48;5;${i}m%03d\x1b[0m " $i
    if [ $((i%16)) -eq 15 ]; then
        echo
    fi
done

