# Notice

`src/tls/` is adapted from `std::tls` of Kova 0.2.0, copyright the Kova authors, under the Apache License 2.0
(`src/tls/LICENSE`). Changes: the check of the server's certificate can be left out, a self-signed
certificate among the roots is trusted (`trust.kova`), a connection splits into two halves, and what only `std` can call was replaced.
