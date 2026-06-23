(** A lightweight, language-agnostic library for source code indentation.

    {1 Tutorial}

    This library is designed to help you write code formatters and linters
    simply by traversing your Abstract Syntax Tree (AST). It does not need to
    understand your language's grammar or lexical structure.

    {2 How it works}

    1. Create an Libolint context using {!create}. 2. Traverse your AST
    top-down. For every node you visit, call {!set_indent} with the node's line
    number, column number, and the desired absolute indentation (in number of
    spaces). 3. The library automatically resolves conflicts: if multiple AST
    nodes exist on the same line, it only applies the indentation of the
    {b leftmost} node (the one with the smallest column number). If two nodes
    start at the exact same location, the first one reported (usually the
    outermost node) wins. 4. Call {!process_file} to rewrite the source file.

    {2 Example}

    {[
    let format_code ast input_file output_file =
      let t = Libolint.create input_file in

      let rec visit depth node =
        let spaces = depth * 2 in
        Libolint.set_indent t ~line:node.line ~column:node.col ~indent:spaces;

        List.iter (visit (depth + 1)) node.children
      in

      visit 0 ast;
      Libolint.process_file t ~output_path:output_file
    ]} *)

(** {1 API Reference} *)

type t
(** The abstract state containing recorded indentations. *)

val create : input_path:string -> t
(** [create ~input_path] initializes a new, empty indentation context for the
    indenting the given file *)

val create_channel : in_channel -> t
(** [create_channel ic] initializes a new, empty indentation context for the
    files at the given input channel *)

val set_indent :
  t ->
  start_line:int ->
  start_col:int ->
  end_line:int ->
  depth:int ->
  indent:int ->
  unit
(** [set_indent t ~start_line ~start_col ~end_line ~depth ~indent] records a
    desired indentation.

    @param start_line The 1-indexed line number where the AST node starts.
    @param start_col The 0-indexed column number where the AST node starts.
    @param stop_line The 1-indexed line number where the AST node stop.
    @param indent The exact number of spaces the line should begin with. *)

val align_indent :
  t ->
  anchor_line:int ->
  anchor_col:int ->
  start_line:int ->
  start_col:int ->
  end_line:int ->
  depth:int ->
  offset:int ->
  unit
(** [align_indent t ~anchor_line ~anchor_col ~start_line ~start_col ~end_line
     ~offset] records a desired indentation relative to an anchor (lisp-style).

    @param start_line The 1-indexed line number where the AST node starts.
    @param start_col The 0-indexed column number where the AST node starts.
    @param stop_line The 1-indexed line number where the AST node stop.
    @param anchor_line The 1-indexed line number where the anchor starts.
    @param anchor_col The 0-indexed column number where the anchor starts.
    @param offset
      The offset of spaces the line should begin with relative to the anchor. *)

val preserve :
  t -> start_line:int -> start_col:int -> end_line:int -> depth:int -> unit
(** [preserve t ~start_line ~start_col ~end_line] avoid modifying the
    indentation.

    @param start_line The 1-indexed line number where the AST node starts.
    @param start_col The 0-indexed column number where the AST node starts.
    @param stop_line The 1-indexed line number where the AST node stop. *)

val process_file : t -> output_path:string -> unit
(** [process_file t ~output_path] applies the recorded indentations, and writes
    the beautifully formatted result to [output_path].

    If no indentation was recorded for a specific line, that line is copied
    exactly as it was in the original file. Entirely blank lines are kept blank.
*)

val process_channels : t -> oc:out_channel -> unit
(** [process_channels t ~oc] is identical to {!process_file}, but operates
    directly on I/O channels. This is particularly useful for unit testing or
    piping from standard input to standard output.

    Note: This function does {b not} close the channels. The caller is
    responsible for closing [oc]. *)
