{
  open Parser
  open Lexing

  exception SyntaxError of string

let next_line lexbuf =
  let pos = lexbuf.lex_curr_p in
  lexbuf.lex_curr_p <-
    { pos with pos_bol = pos.pos_cnum;
      pos_lnum = pos.pos_lnum + 1;
    }
   
}


let white = [' ' '\t']+
let digit = ['0'-'9']
let int = '-'? digit+
let letter = ['a'-'z' 'A'-'Z']
let id = letter+
let newline = "\r" | "\n"| "\r\n"

rule read = 
  parse
  | white { read lexbuf }
  | newline  {next_line lexbuf; read lexbuf }
  | int { INT (int_of_string (Lexing.lexeme lexbuf)) }
  | "true" { TRUE }
  | "false" { FALSE }
  | "<=" { LEQ }
  | "let" { LET }
  | "in" { IN }
  | "if" { IF }
  | "then" { THEN }
  | "else" { ELSE }
  | '*' { TIMES }
  | '+' { PLUS }
  | '(' { LPAREN }
  | ')' { RPAREN }
  | '=' { EQUALS }
  | id { ID (Lexing.lexeme lexbuf) }
  | _ { raise (SyntaxError ("Unexpected char: "^ Lexing.lexeme lexbuf))}
  | eof {EOF}
  
