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

let do_linting ~input ~output =
  let in_chan1 = open_in input in
  try
    let lex1 = Lexing.from_channel in_chan1 in
    let ast = Parser.prog Lexer.read lex1 in
    let t = Libolint.create ~input_path:input in
    record ~depth:0 t 0 ast;
    Libolint.process_file t ~output_path:output
  with Lexer.SyntaxError msg ->
    Printf.fprintf stdout "%s%!" msg;
    close_in in_chan1

let () =
  let sysArg = Sys.argv in
  if Array.length sysArg > 2 then
    do_linting ~input:sysArg.(1) ~output:sysArg.(2)
  else do_linting ~input:sysArg.(1) ~output:sysArg.(1)
