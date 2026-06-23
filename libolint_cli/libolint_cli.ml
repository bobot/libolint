open Cmdliner

(** Helper to read an entire file into memory (useful for --check comparisons)
*)
let read_file_to_string path =
  let ic = open_in path in
  let len = in_channel_length ic in
  let bytes = Bytes.create len in
  really_input ic bytes 0 len;
  close_in ic;
  Bytes.to_string bytes

(** Helper to copy stdin to a temporary file so we can read it twice *)
let copy_channel_to_file ic path =
  let oc = open_out path in
  try
    while true do
      output_string oc (input_line ic);
      output_char oc '\n'
    done
  with End_of_file -> close_out oc

(** The core execution logic *)
let execute populate_env input output in_place check =
  (* 1. Resolve the source file. If stdin, dump it to a temporary file. *)
  let source_path, is_temp_source =
    match input with
    | Some path -> (path, false)
    | None ->
        let path = Filename.temp_file "Libolint_in" ".src" in
        copy_channel_to_file stdin path;
        (path, true)
  in

  (* 2. Let the developer's visitor parse the file and populate the environment *)
  let env = Libolint.create () in
  let ic_ast = open_in source_path in
  (try
     populate_env env ic_ast;
     close_in ic_ast
   with e ->
     close_in_noerr ic_ast;
     if is_temp_source then Sys.remove source_path;
     raise e);

  (* 3. Apply the formatting based on CLI flags *)
  let cleanup () = if is_temp_source then Sys.remove source_path in

  if check then begin
    let path_out = Filename.temp_file "Libolint_out" ".src" in
    Libolint.process_file env ~input_path:source_path ~output_path:path_out;

    let original = read_file_to_string source_path in
    let formatted = read_file_to_string path_out in

    Sys.remove path_out;
    cleanup ();

    if original <> formatted then begin
      Printf.eprintf
        "Formatting check failed: The file is not correctly indented.\n%!";
      exit 1
    end
    else begin
      Printf.printf "Formatting check passed.\n%!";
      exit 0
    end
  end
  else if in_place then
    begin match input with
    | None ->
        Printf.eprintf
          "Error: Cannot use --in-place (-i) when reading from stdin.\n%!";
        cleanup ();
        exit 1
    | Some path ->
        let path_out = Filename.temp_file "Libolint_out" ".src" in
        Libolint.process_file env ~input_path:source_path ~output_path:path_out;
        Sys.rename path_out path;
        exit 0
    end
  else
    begin match output with
    | Some out_path ->
        Libolint.process_file env ~input_path:source_path ~output_path:out_path;
        cleanup ();
        exit 0
    | None ->
        let ic = open_in source_path in
        Libolint.process_channels env ~ic ~oc:stdout;
        close_in ic;
        cleanup ();
        exit 0
    end

(** Command-line argument definitions *)
let run ~name ~version ~doc populate_env =
  let input =
    let doc = "Input file to format. If omitted, reads from standard input." in
    Arg.(value & pos 0 (some string) None & info [] ~docv:"FILE" ~doc)
  in
  let output =
    let doc = "Output file. If omitted, writes to standard output." in
    Arg.(
      value & opt (some string) None & info [ "o"; "output" ] ~docv:"FILE" ~doc)
  in
  let in_place =
    let doc = "Modify the input file in-place." in
    Arg.(value & flag & info [ "i"; "in-place" ] ~doc)
  in
  let check =
    let doc =
      "Check if the file is correctly formatted. Exits with code 1 if it is \
       not. Useful for CI pipelines."
    in
    Arg.(value & flag & info [ "check" ] ~doc)
  in

  let term =
    Term.(const (execute populate_env) $ input $ output $ in_place $ check)
  in
  let info = Cmd.info name ~version ~doc in
  let cmd = Cmd.v info term in

  exit (Cmd.eval cmd)
