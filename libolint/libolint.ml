type t = (int, int * int) Hashtbl.t

let create () : t = Hashtbl.create 256

let set_indent (t : t) ~line ~column ~indent =
  match Hashtbl.find_opt t line with
  | None -> Hashtbl.replace t line (column, indent)
  | Some (existing_col, _) ->
      if column < existing_col then Hashtbl.replace t line (column, indent)

let trim_leading_whitespace str =
  let len = String.length str in
  let rec skip i =
    if i >= len then ""
    else
      match str.[i] with
      | ' ' | '\t' -> skip (i + 1)
      | _ -> String.sub str i (len - i)
  in
  skip 0

let process_channels (t : t) ~ic ~oc =
  let rec process_lines line_num =
    match input_line ic with
    | line ->
        let trimmed = trim_leading_whitespace line in
        let new_line =
          if trimmed = "" then ""
          else
            match Hashtbl.find_opt t line_num with
            | Some (_, indent) -> String.make indent ' ' ^ trimmed
            | None -> line
        in
        output_string oc new_line;
        output_string oc "\n";
        process_lines (line_num + 1)
    | exception End_of_file -> ()
  in
  process_lines 1

let process_file (t : t) ~input_path ~output_path =
  let ic = open_in input_path in
  let oc = open_out output_path in
  match process_channels t ~ic ~oc with
  | () ->
      close_in ic;
      close_out oc
  | exception e ->
      (* Ensure channels are closed even if an unexpected error occurs *)
      close_in_noerr ic;
      close_out_noerr oc;
      raise e
