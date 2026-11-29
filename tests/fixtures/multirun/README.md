# Independent jHiccup captures

Three sequential recordings made on November 29, 2026 on macOS Apple Silicon with Java 17.0.6, using the checksum-pinned jHiccup 2.0.10 distribution referenced by `scripts/capture-jhiccup.sh`.

Each recording used a new JVM process with `-d 0 -i 1000 -t 3500 -l run-N.hlog`. Latency units are nanoseconds. The files record local platform scheduling latency under the conditions of this demonstration. They support repeatable analysis of the observed runs.
