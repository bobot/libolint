(lang dune 3.20)

(generate_opam_files true)
(using menhir 3.0)

(name libolint)
(version 0.1)

(package
 (name libolint)
 (depends (menhir :tests))
)

(package
 (name libolint_cli)
 (depends 
 (libolint (= :version))
 fileutils
 (cmdliner (>= "2.1.0")))
)
