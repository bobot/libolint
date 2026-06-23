(** Command-line interface generator for Libolint-based formatters. *)

val run :
  name:string ->
  version:string ->
  doc:string ->
  (Libolint.t -> in_channel -> unit) ->
  unit
(** [run ~name ~version ~doc populate_env] generates a fully-featured command
    line tool and evaluates it.

    @param name The name of your executable (e.g., "my_linter").
    @param version The version string of your executable.
    @param doc A short description of your tool.
    @param populate_env
      A callback function provided by you. It receives an empty [Libolint.t]
      context and an [in_channel] containing the source code. Your job is to
      parse the channel into an AST and call [Libolint.set_indent]. *)
