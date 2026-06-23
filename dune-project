(lang dune 3.20)

(generate_opam_files true)

(package
 (name libolint)
)

(package
 (name libolint_cli)
 (depends (cmdliner (>= "2.1.0")))
)
