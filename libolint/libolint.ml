type rule =
  | Absolute of int
  | Align_to of { anchor_line : int; anchor_col : int; offset : int }
  | Preserve

type priority =
  | Start  (** At the start the outer rule as the priority *)
  | Middle
      (** Otherwise it just gives a default if no other inner ast is present *)

type t = {
  lines : string array;
  first_cols : int array;
  rules : (int, priority * int * rule) Hashtbl.t;
      (* Maps line -> (depth, rule) *)
}
(** The library state now holds the source code context! *)

(** Helper to find the index of the first non-whitespace character *)
let get_first_col str =
  let len = String.length str in
  let rec loop i =
    if i >= len then len
    else match str.[i] with ' ' | '\t' -> loop (i + 1) | _ -> i
  in
  loop 0

(** Create the state by reading the input upfront *)
let create_channel ic =
  let rec read_lines ic acc =
    match input_line ic with
    | line -> read_lines ic (line :: acc)
    | exception End_of_file -> List.rev acc
  in
  let lines_list = read_lines ic [] in
  let lines = Array.of_list lines_list in
  let first_cols = Array.map get_first_col lines in
  { lines; first_cols; rules = Hashtbl.create (Array.length lines) }

let create ~input_path =
  let ic = open_in input_path in
  match create_channel ic with
  | t ->
      close_in ic;
      t
  | exception e ->
      (* Ensure channels are closed even if an unexpected error occurs *)
      close_in_noerr ic;
      raise e

let add_rule t ~depth ~rule ~priority line =
  let update =
    match (priority, Hashtbl.find_opt t.rules line) with
    | _, None -> true
    | Middle, Some (Middle, existing_depth, _) -> depth > existing_depth
    | Start, Some (Start, existing_depth, _) -> depth < existing_depth
    | Middle, Some (Start, _, _) -> false (* Should we check the depth? *)
    | Start, Some (Middle, _, _) -> true
  in
  if update then Hashtbl.replace t.rules line (priority, depth, rule)

let set_span t ~start_line ~start_col ~end_line ~depth rule =
  if start_col <= t.first_cols.(start_line - 1) then
    (* Does this AST node own the left edge of this line? *)
    add_rule t ~depth ~rule ~priority:Start start_line;

  for line = start_line + 1 to end_line do
    (* If it spans into subsequent lines, it naturally wraps around the left edge *)
    add_rule t ~depth ~rule ~priority:Middle line
  done

(** Standard block indentation *)
let set_indent t ~start_line ~start_col ~end_line ~depth ~indent =
  set_span t ~start_line ~start_col ~end_line ~depth (Absolute indent)

(** Lisp-style vertical alignment. "Make this line align with the token that
    originally started at [anchor_col] on [anchor_line]." *)
let align_indent t ~anchor_line ~anchor_col ~start_line ~start_col ~end_line
    ~depth ~offset =
  set_span t ~start_line ~start_col ~end_line ~depth
  @@ Align_to { anchor_line; anchor_col; offset }

let preserve t ~start_line ~start_col ~end_line ~depth =
  set_span t ~start_line ~start_col ~end_line ~depth Preserve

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

let process_channels (t : t) ~oc =
  let lines = t.lines in
  let num_lines = Array.length lines in

  (* Array to store the final applied indentation for each line *)
  let final_indents = Array.make (num_lines + 1) 0 in

  (* Step 1: Calculate new indents top-to-bottom so shifts resolve correctly *)
  for i = 0 to num_lines - 1 do
    let line_num = i + 1 in
    let original_text = lines.(i) in
    let trimmed = trim_leading_whitespace original_text in
    let original_leading_spaces =
      String.length original_text - String.length trimmed
    in

    match Hashtbl.find_opt t.rules line_num with
    | None | Some (_, _, Preserve) ->
        (* Preserve exactly the original spaces *)
        final_indents.(line_num) <- original_leading_spaces
    | Some (_, _, Absolute indent) -> final_indents.(line_num) <- indent
    | Some (_, _, Align_to { anchor_line; anchor_col = original_col; offset })
      ->
        (* Calculate how much the anchor's line was shifted by the formatter *)
        let anchor_original_spaces =
          let text = lines.(anchor_line - 1) in
          String.length text - String.length (trim_leading_whitespace text)
        in
        let anchor_shift =
          final_indents.(anchor_line) - anchor_original_spaces
        in

        (* The new indent is the parent's original column, plus the shift, plus any offset *)
        final_indents.(line_num) <- original_col + anchor_shift + offset
  done;

  (* Step 2: Write out the formatted text *)
  for i = 0 to num_lines - 1 do
    let trimmed = trim_leading_whitespace lines.(i) in
    if trimmed = "" then begin
      output_string oc "\n"
    end
    else begin
      let indent = final_indents.(i + 1) in
      output_string oc (String.make indent ' ');
      output_string oc trimmed;
      output_string oc "\n"
    end
  done

let process_file (t : t) ~output_path =
  let oc = open_out output_path in
  match process_channels t ~oc with
  | () -> close_out oc
  | exception e ->
      (* Ensure channels are closed even if an unexpected error occurs *)
      close_out_noerr oc;
      raise e
