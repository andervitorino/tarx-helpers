# tarx-helpers

Small bash helpers for creating and extracting tar archives without letting
absolute paths or `..` segments escape the destination directory.

Entry point is `bin/tarx`:

    bin/tarx create backup.tar.gz /var/log/nginx
    bin/tarx list backup.tar.gz
    bin/tarx extract backup.tar.gz /tmp/restore

`extract` lists members first and exits 2 when any path is unsafe, so a tarball
from somewhere else cannot drop files outside the destination.

Run the test suite with `bash tests/run_tests.sh`.

MIT licensed.
