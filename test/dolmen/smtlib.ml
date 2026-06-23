module Smtlib2 =
  Dolmen.Smtlib2.Script.V2_6.Make (Dolmen.Std.Loc) (Dolmen.Std.Id)
    (Dolmen.Std.Term)
    (Dolmen.Std.Statement)
    (Dolmen.Std.Extensions.Smtlib2)

open Base

let begin_pos file (loc : Dolmen_std.Loc.t) =
  let loc = Dolmen_std.Loc.loc file loc in
  (loc.start_line, loc.start_column)

let end_pos file (loc : Dolmen_std.Loc.t) =
  let loc = Dolmen_std.Loc.loc file loc in
  (loc.stop_line, loc.stop_column)

let rec rterm ~anchor_line ~anchor_col ~depth file t offset
    (e : Dolmen.Std.Term.t) =
  let ((start_line, start_col) as ll) = begin_pos file e.loc in
  let ((end_line, _) as ls) = end_pos file e.loc in
  Stdlib.Format.eprintf "(%2i,%2i -- %2i,%2i): %a@." (fst ll) (snd ll) (fst ls)
    (snd ls) Dolmen.Std.Term.print e;
  Libolint.align_indent ~start_line ~start_col ~end_line ~anchor_line
    ~anchor_col ~offset ~depth t;
  begin match e.term with
  | Dolmen.Std.Term.Symbol _ -> ()
  | Dolmen.Std.Term.Builtin _ -> ()
  | Dolmen.Std.Term.Colon (t1, t2) ->
      rterm ~anchor_line:start_line ~anchor_col:start_col ~depth:(depth + 1)
        file t 1 t1;
      rterm ~anchor_line:start_line ~anchor_col:start_col ~depth:(depth + 1)
        file t 1 t2
  | Dolmen.Std.Term.App (t1, l) ->
      rterm ~anchor_line:start_line ~anchor_col:start_col ~depth:(depth + 1)
        file t 1 t1;
      List.iter
        ~f:
          (rterm ~anchor_line:start_line ~anchor_col:start_col
             ~depth:(depth + 1) file t 1)
        l
  | Dolmen.Std.Term.Binder (_, tl, t1) ->
      List.iter
        ~f:
          (rterm ~anchor_line:start_line ~anchor_col:start_col
             ~depth:(depth + 1) file t 9)
        tl;
      rterm ~anchor_line:start_line ~anchor_col:start_col ~depth:(depth + 1)
        file t 1 t1
  | Dolmen.Std.Term.Match (_, _) -> ()
  end

let rec record ~depth file t indent (e : Smtlib2.statement) =
  let ((start_line, start_col) as ll) = begin_pos file e.loc in
  let ((end_line, _) as ls) = end_pos file e.loc in
  Stdlib.Format.eprintf "(%2i,%2i -- %2i,%2i): %a@." (fst ll) (snd ll) (fst ls)
    (snd ls) Dolmen.Std.Statement.print e;
  Libolint.set_indent t ~start_line ~start_col ~end_line ~depth:(depth + 1)
    ~indent;
  begin match e.descr with
  | Dolmen.Std.Statement.Pack l -> List.iter ~f:(record ~depth file t indent) l
  | Dolmen.Std.Statement.Pop _ | Dolmen.Std.Statement.Push _
  | Dolmen.Std.Statement.Reset_assertions ->
      ()
  | Dolmen.Std.Statement.Other _ -> ()
  | Dolmen.Std.Statement.Prove _ -> ()
  | Dolmen.Std.Statement.Clause l ->
      List.iter
        ~f:
          (rterm ~depth:(depth + 1) ~anchor_line:start_line
             ~anchor_col:start_col file t (indent + 1))
        l
  | Dolmen.Std.Statement.Antecedent term ->
      rterm ~depth:(depth + 1) ~anchor_line:start_line ~anchor_col:start_col
        file t (indent + 1) term
  | Dolmen.Std.Statement.Consequent _ -> ()
  | Dolmen.Std.Statement.Include _ -> ()
  | Dolmen.Std.Statement.Set_logic _ -> ()
  | Dolmen.Std.Statement.Get_info _ -> ()
  | Dolmen.Std.Statement.Set_info _ -> ()
  | Dolmen.Std.Statement.Get_option _ -> ()
  | Dolmen.Std.Statement.Set_option _ -> ()
  | Dolmen.Std.Statement.Defs _ -> ()
  | Dolmen.Std.Statement.Decls _ -> ()
  | Dolmen.Std.Statement.Get_proof -> ()
  | Dolmen.Std.Statement.Get_unsat_core -> ()
  | Dolmen.Std.Statement.Get_unsat_assumptions -> ()
  | Dolmen.Std.Statement.Get_model -> ()
  | Dolmen.Std.Statement.Get_value _ -> ()
  | Dolmen.Std.Statement.Get_assignment -> ()
  | Dolmen.Std.Statement.Get_assertions -> ()
  | Dolmen.Std.Statement.Echo _ -> ()
  | Dolmen.Std.Statement.Reset -> ()
  | Dolmen.Std.Statement.Exit -> ()
  end

let do_Libolint ~input ~output =
  let file, stmts = Smtlib2.parse_all (`File input) in
  let t = Libolint.create ~input_path:input in
  List.iter ~f:(record ~depth:0 file t 0) (Lazy.force stmts);
  Libolint.process_file t ~output_path:output

let () =
  let sysArg = Sys.get_argv () in
  if Array.length sysArg > 2 then
    do_Libolint ~input:sysArg.(1) ~output:sysArg.(2)
  else do_Libolint ~input:sysArg.(1) ~output:sysArg.(1)
