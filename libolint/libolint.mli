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
      let Libolint = Libolint.create () in

      let rec visit depth node =
        let spaces = depth * 2 in
        Libolint.set_indent Libolint ~line:node.line ~column:node.col
          ~indent:spaces;

        List.iter (visit (depth + 1)) node.children
      in

      visit 0 ast;
      Libolint.process_file Libolint ~input_path:input_file
        ~output_path:output_file
    ]} *)

(** {1 API Reference} *)

type t
(** The abstract state containing recorded indentations. *)

val create : unit -> t
(** [create ()] initializes a new, empty indentation context. *)

val set_indent : t -> line:int -> column:int -> indent:int -> unit
(** [set_indent t ~line ~column ~indent] records a desired indentation.

    @param line The 1-indexed line number where the AST node starts.
    @param column The 0-indexed column number where the AST node starts.
    @param indent The exact number of spaces the line should begin with. *)

val process_file : t -> input_path:string -> output_path:string -> unit
(** [process_file t ~input_path ~output_path] reads the original source code
    from [input_path], applies the recorded indentations, and writes the
    beautifully formatted result to [output_path].

    If no indentation was recorded for a specific line, that line is copied
    exactly as it was in the original file. Entirely blank lines are kept blank.
*)

val process_channels : t -> ic:in_channel -> oc:out_channel -> unit
(** [process_channels t ~ic ~oc] is identical to {!process_file}, but operates
    directly on I/O channels. This is particularly useful for unit testing or
    piping from standard input to standard output.

    Note: This function does {b not} close the channels. The caller is
    responsible for closing [ic] and [oc]. *)
