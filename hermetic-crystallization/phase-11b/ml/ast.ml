(* Phase 11.B — ML compiler: source syntax and P-machine target syntax. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The admitted source subset (see phase-11b-charter.md section 4):
     int64 literals, variables, unary minus, binary
     + - * / % == != < <= > >=, array literals [e, ...], indexing a[i],
     len(a), sum(a), let, assignment, print, return, non-recursive
     functions with the v2 calling convention.
   Unsupported constructs are rejected with an explicit error, never
   silently faked. This file also carries the target syntax: exactly
   the 29 operations of hermetic-crystallization/src/pmachine.hpp.
   No other instruction is ever emitted by the lowering pass.
*)

(* ---------- Source syntax ----------
   Every expression and statement node carries its source line (the
   line of its first token). The lowering pass (lowering.ml) copies
   each node's line onto the instructions it emits, so the
   disassembly shows the originating source line (PH11B-ML-002).
   A node built by a transformation keeps the line of the node it
   replaces, unless it IS a subexpression returned unchanged, in
   which case it keeps its own line. *)

type binop = Add | Sub | Mul | Div | Mod | Eq | Ne | Lt | Le | Gt | Ge

type expr_node =
  | Int of int64
  | Var of string
  | Neg of expr
  | Bin of binop * expr * expr
  | Arr of expr list
  | Index of expr * expr
  | Len of expr
  | Sum of expr
  | Call of string * expr list

and expr = { node : expr_node; line : int }

type stmt_node =
  | Let of string * expr
  | Assign of string * expr
  | Print of expr
  | Return of expr

type stmt = { snode : stmt_node; line : int }

type fn_def = { name : string; params : string list; body : stmt list; line : int }

type program = { functions : fn_def list; stmts : stmt list }

(* ---------- P-machine target syntax ---------- *)

type op =
  | Lit | Lod | Sto | Add | Sub | Mul | Div | Mod | Neg
  | Eq | Ne | Lt | Le | Gt | Ge
  | Jmp | Jz | Call | Ret | Halt
  | Print | Dup | Drop | Swap
  | Aload | Astore | Alen

type instr = { op : op; arg : int64; line : int }

(* Failure classes: exactly the Fail enum of pmachine.hpp. *)
type fail =
  | None
  | StackUnderflow | StackOverflow | DivByZero | BadAddress
  | BadJump | CallUnderflow | StepLimit | NotHalted | ArithOverflow

let op_name = function
  | Lit -> "LIT" | Lod -> "LOD" | Sto -> "STO"
  | Add -> "ADD" | Sub -> "SUB" | Mul -> "MUL" | Div -> "DIV" | Mod -> "MOD"
  | Neg -> "NEG"
  | Eq -> "EQ" | Ne -> "NE" | Lt -> "LT" | Le -> "LE" | Gt -> "GT" | Ge -> "GE"
  | Jmp -> "JMP" | Jz -> "JZ" | Call -> "CALL" | Ret -> "RET" | Halt -> "HALT"
  | Print -> "PRINT" | Dup -> "DUP" | Drop -> "DROP" | Swap -> "SWAP"
  | Aload -> "ALOAD" | Astore -> "ASTORE" | Alen -> "ALEN"

let fail_name = function
  | None -> "None"
  | StackUnderflow -> "StackUnderflow" | StackOverflow -> "StackOverflow"
  | DivByZero -> "DivByZero" | BadAddress -> "BadAddress"
  | BadJump -> "BadJump" | CallUnderflow -> "CallUnderflow"
  | StepLimit -> "StepLimit" | NotHalted -> "NotHalted"
  | ArithOverflow -> "ArithOverflow"

let has_arg = function
  | Lit | Lod | Sto | Jmp | Jz | Call -> true
  | _ -> false

let instr_to_string i =
  if has_arg i.op then
    Printf.sprintf "%s %Ld" (op_name i.op) i.arg
  else
    op_name i.op

let disassemble code =
  let buf = Buffer.create 256 in
  List.iteri (fun idx i ->
    Buffer.add_string buf (string_of_int idx);
    Buffer.add_string buf ": ";
    Buffer.add_string buf (instr_to_string i);
    if i.line > 0 then begin
      Buffer.add_string buf "   ; line ";
      Buffer.add_string buf (string_of_int i.line)
    end;
    Buffer.add_char buf '\n'
  ) code;
  Buffer.contents buf

(* ---------- Source printer (S-expression form, for receipts) ---------- *)

let binop_name : binop -> string = function
  | Add -> "+" | Sub -> "-" | Mul -> "*" | Div -> "/" | Mod -> "%"
  | Eq -> "==" | Ne -> "!=" | Lt -> "<" | Le -> "<=" | Gt -> ">" | Ge -> ">="

let rec expr_to_string e =
  match e.node with
  | Int n -> Int64.to_string n
  | Var x -> x
  | Neg e -> "(- " ^ expr_to_string e ^ ")"
  | Bin (op, a, b) ->
      "(" ^ binop_name op ^ " " ^ expr_to_string a ^ " " ^ expr_to_string b ^ ")"
  | Arr es -> "[" ^ String.concat " " (List.map expr_to_string es) ^ "]"
  | Index (a, i) -> "(index " ^ expr_to_string a ^ " " ^ expr_to_string i ^ ")"
  | Len e -> "(len " ^ expr_to_string e ^ ")"
  | Sum e -> "(sum " ^ expr_to_string e ^ ")"
  | Call (f, args) ->
      "(" ^ f ^ " " ^ String.concat " " (List.map expr_to_string args) ^ ")"

(* ---------- Lexer (mirrors grammar.hpp lex) ---------- *)

type token_kind =
  | TInt of int64 | TIdent of string
  | TLet | TPrint | TFn | TReturn
  | TLBracket | TRBracket | TLParen | TRParen | TLBrace | TRBrace
  | TComma | TSemi | TAssign
  | TPlus | TMinus | TStar | TSlash | TPercent
  | TEqEq | TNotEq | TLt | TLe | TGt | TGe
  | TEof

type token = { kind : token_kind; line : int; col : int }

let is_digit c = c >= '0' && c <= '9'
let is_alpha c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'
let is_alnum c = is_alpha c || is_digit c

let lex (src : string) : (token list, string) result =
  let n = String.length src in
  let toks = ref [] in
  let line = ref 1 in
  let col = ref 1 in
  let i = ref 0 in
  let err msg = Error (Printf.sprintf "line %d: %s" !line msg) in
  let adv () =
    if !i < n && src.[!i] = '\n' then begin line := !line + 1; col := 1 end
    else col := !col + 1;
    i := !i + 1
  in
  let push kind =
    toks := { kind; line = !line; col = !col } :: !toks
  in
  let rec loop () : (token list, string) result =
    if !i >= n then begin
      push TEof;
      Ok (List.rev !toks)
    end else
      let c = src.[!i] in
      if c = ' ' || c = '\t' || c = '\r' || c = '\n' then begin adv (); loop () end
      else if c = '/' && !i + 1 < n && src.[!i + 1] = '/' then begin
        while !i < n && src.[!i] <> '\n' do adv () done;
        loop ()
      end
      else if is_digit c then begin
        let start = !i in
        while !i < n && is_digit src.[!i] do adv () done;
        let text = String.sub src start (!i - start) in
        (match (try Ok (Int64.of_string text) with Failure _ -> Error ()) with
         | Ok v -> push (TInt v); loop ()
         | Error () -> err "integer literal overflow")
      end
      else if is_alpha c then begin
        let start = !i in
        while !i < n && is_alnum src.[!i] do adv () done;
        let id = String.sub src start (!i - start) in
        let kind = match id with
          | "let" -> TLet | "print" -> TPrint | "fn" -> TFn | "return" -> TReturn
          | _ -> TIdent id
        in
        push kind; loop ()
      end
      else begin
        match c with
        | '{' -> adv (); push TLBrace; loop ()
        | '}' -> adv (); push TRBrace; loop ()
        | '[' -> adv (); push TLBracket; loop ()
        | ']' -> adv (); push TRBracket; loop ()
        | '(' -> adv (); push TLParen; loop ()
        | ')' -> adv (); push TRParen; loop ()
        | ',' -> adv (); push TComma; loop ()
        | ';' -> adv (); push TSemi; loop ()
        | '+' -> adv (); push TPlus; loop ()
        | '-' -> adv (); push TMinus; loop ()
        | '*' -> adv (); push TStar; loop ()
        | '/' -> adv (); push TSlash; loop ()
        | '%' -> adv (); push TPercent; loop ()
        | '=' ->
            if !i + 1 < n && src.[!i + 1] = '=' then begin
              adv (); adv (); push TEqEq; loop ()
            end else begin adv (); push TAssign; loop () end
        | '!' ->
            if !i + 1 < n && src.[!i + 1] = '=' then begin
              adv (); adv (); push TNotEq; loop ()
            end else err "unexpected '!'"
        | '<' ->
            if !i + 1 < n && src.[!i + 1] = '=' then begin
              adv (); adv (); push TLe; loop ()
            end else begin adv (); push TLt; loop () end
        | '>' ->
            if !i + 1 < n && src.[!i + 1] = '=' then begin
              adv (); adv (); push TGe; loop ()
            end else begin adv (); push TGt; loop () end
        | _ -> err (Printf.sprintf "unexpected character '%c'" c)
      end
  in
  loop ()

(* ---------- Parser (recursive descent, mirrors grammar.hpp Parser) ---------- *)

type parser = { toks : token array; mutable pos : int }

let peek p = p.toks.(p.pos)
let next p = let t = p.toks.(p.pos) in p.pos <- p.pos + 1; t
let accept p k = if (peek p).kind = k then begin p.pos <- p.pos + 1; true end else false

let expect p k what =
  if (peek p).kind = k then Ok (next p)
  else Error (Printf.sprintf "line %d: expected %s" (peek p).line what)

(* Identifiers carry a name, so they cannot be matched with [expect];
   this is the identifier form. *)
let expect_ident p what =
  match (peek p).kind with
  | TIdent s -> let _ = next p in Ok s
  | _ -> Error (Printf.sprintf "line %d: expected %s" (peek p).line what)

let token_text t = match t.kind with
  | TInt n -> Int64.to_string n
  | TIdent s -> s
  | TLet -> "let" | TPrint -> "print" | TFn -> "fn" | TReturn -> "return"
  | TLBracket -> "[" | TRBracket -> "]" | TLParen -> "(" | TRParen -> ")"
  | TLBrace -> "{" | TRBrace -> "}" | TComma -> "," | TSemi -> ";"
  | TAssign -> "=" | TPlus -> "+" | TMinus -> "-" | TStar -> "*"
  | TSlash -> "/" | TPercent -> "%" | TEqEq -> "==" | TNotEq -> "!="
  | TLt -> "<" | TLe -> "<=" | TGt -> ">" | TGe -> ">=" | TEof -> "end of input"

(* The parser is written with an explicit result monad so that the first
   error is returned, never a partial program. *)
let ( >>= ) r f = match r with Ok x -> f x | Error _ as e -> e
let ( >>| ) r f = match r with Ok x -> Ok (f x) | Error _ as e -> e

let rec parse_expr p = parse_cmp p

and parse_cmp p =
  parse_add p >>= fun l ->
  let rec loop l =
    match (peek p).kind with
    | TEqEq | TNotEq | TLt | TLe | TGt | TGe ->
        let op : binop = match (peek p).kind with
          | TEqEq -> Eq | TNotEq -> Ne | TLt -> Lt | TLe -> Le | TGt -> Gt | _ -> Ge
        in
        let _ = next p in
        parse_add p >>= fun r -> loop { node = Bin (op, l, r); line = l.line }
    | _ -> Ok l
  in
  loop l

and parse_add p =
  parse_mul p >>= fun l ->
  let rec loop l =
    match (peek p).kind with
    | TPlus | TMinus ->
        let op : binop = if (peek p).kind = TPlus then Add else Sub in
        let _ = next p in
        parse_mul p >>= fun r -> loop { node = Bin (op, l, r); line = l.line }
    | _ -> Ok l
  in
  loop l

and parse_mul p =
  parse_unary p >>= fun l ->
  let rec loop l =
    match (peek p).kind with
    | TStar | TSlash | TPercent ->
        let op : binop = match (peek p).kind with
          | TStar -> Mul | TSlash -> Div | _ -> Mod
        in
        let _ = next p in
        parse_unary p >>= fun r -> loop { node = Bin (op, l, r); line = l.line }
    | _ -> Ok l
  in
  loop l

and parse_unary p =
  if (peek p).kind = TMinus then begin
    let minus = next p in
    parse_unary p >>| fun e -> ({ node = Neg e; line = minus.line } : expr)
  end else
    parse_postfix p

and parse_postfix p =
  parse_primary p >>= fun e ->
  let rec loop e =
    if (peek p).kind = TLBracket then begin
      let _ = next p in
      parse_expr p >>= fun idx ->
      expect p TRBracket "']'" >>= fun _ ->
      loop { node = Index (e, idx); line = e.line }
    end else
      Ok e
  in
  loop e

and parse_primary p =
  let t = peek p in
  match t.kind with
  | TInt n -> let _ = next p in Ok { node = Int n; line = t.line }
  | TIdent name ->
      let _ = next p in
      if (peek p).kind = TLParen then begin
        let _ = next p in
        (if (peek p).kind = TRParen then Ok []
         else
           parse_expr p >>= fun first ->
           let rec rest acc =
             if accept p TComma then
               parse_expr p >>= fun e -> rest (e :: acc)
             else Ok (List.rev acc)
           in
           rest [first])
        >>= fun args ->
        expect p TRParen "')'" >>= fun _ ->
        (match name, args with
         | "len", [ e ] -> Ok ({ node = Len e; line = t.line } : expr)
         | "len", _ ->
             Error
               (Printf.sprintf "line %d: len() takes exactly 1 argument"
                  t.line)
         | "sum", [ e ] -> Ok ({ node = Sum e; line = t.line } : expr)
         | "sum", _ ->
             Error
               (Printf.sprintf "line %d: sum() takes exactly 1 argument"
                  t.line)
         | _ -> Ok ({ node = Call (name, args); line = t.line } : expr))
      end else
        Ok { node = Var name; line = t.line }
  | TLBracket ->
      let _ = next p in
      (if (peek p).kind = TRBracket then Ok []
       else
         parse_expr p >>= fun first ->
         let rec rest acc =
           if accept p TComma then
             parse_expr p >>= fun e -> rest (e :: acc)
           else Ok (List.rev acc)
         in
         rest [first])
      >>= fun args ->
      expect p TRBracket "']'" >>| fun _ -> { node = Arr args; line = t.line }
  | TLParen ->
      let _ = next p in
      parse_expr p >>= fun e ->
      expect p TRParen "')'" >>| fun _ -> e
  | _ ->
      Error (Printf.sprintf "line %d: expected expression, got '%s'"
               t.line (token_text t))

let parse_stmt p =
  let t = peek p in
  match t.kind with
  | TReturn ->
      let _ = next p in
      parse_expr p >>= fun e ->
      expect p TSemi "';'" >>| fun _ -> { snode = Return e; line = t.line }
  | TLet ->
      let _ = next p in
      expect_ident p "identifier after let" >>= fun name ->
      expect p TAssign "'='" >>= fun _ ->
      parse_expr p >>= fun e ->
      expect p TSemi "';'" >>| fun _ -> { snode = Let (name, e); line = t.line }
  | TPrint ->
      let _ = next p in
      parse_expr p >>= fun e ->
      expect p TSemi "';'" >>| fun _ -> ({ snode = Print e; line = t.line } : stmt)
  | TIdent name ->
      let _ = next p in
      expect p TAssign "'='" >>= fun _ ->
      parse_expr p >>= fun e ->
      expect p TSemi "';'" >>| fun _ -> { snode = Assign (name, e); line = t.line }
  | _ ->
      Error (Printf.sprintf "line %d: expected statement" t.line)

let parse_fn p =
  let line = (peek p).line in
  let _ = next p in (* fn *)
  expect_ident p "function name after fn" >>= fun name ->
  expect p TLParen "'('" >>= fun _ ->
  (if (peek p).kind = TRParen then Ok []
   else
     expect_ident p "parameter name" >>= fun first_name ->
     let rec rest acc =
       if accept p TComma then
         expect_ident p "parameter name" >>= fun qn ->
         rest (qn :: acc)
       else Ok (List.rev acc)
     in
     rest [first_name])
  >>= fun params ->
  expect p TRParen "')'" >>= fun _ ->
  expect p TLBrace "'{'" >>= fun _ ->
  let rec body acc =
    if (peek p).kind = TRBrace then Ok (List.rev acc)
    else if (peek p).kind = TEof then
      Error (Printf.sprintf "line %d: unterminated function body" (peek p).line)
    else
      parse_stmt p >>= fun s -> body (s :: acc)
  in
  body [] >>= fun stmts ->
  let _ = next p in (* } *)
  Ok { name; params; body = stmts; line }

let parse_program (src : string) : (program, string) result =
  lex src >>= fun toks ->
  let p = { toks = Array.of_list toks; pos = 0 } in
  let rec loop fns stmts =
    match (peek p).kind with
    | TEof -> Ok { functions = List.rev fns; stmts = List.rev stmts }
    | TFn -> parse_fn p >>= fun f -> loop (f :: fns) stmts
    | _ -> parse_stmt p >>= fun s -> loop fns (s :: stmts)
  in
  loop [] []
