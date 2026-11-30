# POSIX awk insertion sort for tab-delimited numeric rows (no trailing tab).
{
    n = split($0, a, "\t")
    if (n == 0) {
        printf "\n"
        next
    }
    for (i = 2; i <= n; i++) {
        key = a[i]
        j = i - 1
        while (j >= 1 && a[j] + 0 > key + 0) {
            a[j + 1] = a[j]
            j--
        }
        a[j + 1] = key
    }
    for (i = 1; i <= n; i++) {
        printf "%s%s", a[i], (i < n ? "\t" : "\n")
    }
}
