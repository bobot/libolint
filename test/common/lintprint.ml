let rec record ~depth t indent (e : Ast.expr) =
  let beginloc = fst e.loc in
  let endloc = snd e.loc in
  Libolint.set_indent ~depth t ~start_line:beginloc.pos_lnum
    ~start_col:beginloc.pos_cnum ~end_line:endloc.pos_lnum ~indent;
  match e.node with
  | Binop (_, e1, e2) | Let (_, e1, e2) ->
      record ~depth:(depth + 1) t (indent + 1) e1;
      record ~depth:(depth + 1) t (indent + 1) e2
  | If (c, e1, e2) ->
      record ~depth:(depth + 1) t (indent + 1) c;
      record ~depth:(depth + 1) t (indent + 1) e1;
      record ~depth:(depth + 1) t (indent + 1) e2
  | Par e -> record ~depth:(depth + 1) t (indent + 1) e
  | _ -> ()

let () =
  Libolint_cli.run ~name:"lintprint" ~version:"0.0"
    ~doc:"Linter for a mini-arithmetic" (fun t cin ->
      let lex1 = Lexing.from_channel cin in
      let ast = Parser.prog Lexer.read lex1 in
      record ~depth:0 t 0 ast)
