/* ast.h — GPU-COBOL AST declarations (idiom stack).
   SPDX-License-Identifier: AGPL-3.0-only
   Derived strictly from the usage in ast.c. The lexer owns the
   authoritative token set; the GcTokenKind values below are the minimal
   set ast.c names (TOK_FLOAT, TOK_STRING) plus the operator kinds it
   passes through gc_token_kind_name(). gc_arena_alloc and
   gc_token_kind_name are defined by the arena and lexer modules. */
#ifndef GC_AST_H
#define GC_AST_H

#include <stddef.h>
#include <stdio.h>
#include <string.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Arena (opaque; defined by the arena module). */
typedef struct GcArena GcArena;
void *gc_arena_alloc(GcArena *a, size_t size);

/* Token kinds (lexer-owned; minimal set named by ast.c). */
typedef enum {
    TOK_EOF = 0,
    TOK_INT,
    TOK_FLOAT,
    TOK_STRING,
    TOK_IDENT,
    TOK_PLUS, TOK_MINUS, TOK_STAR, TOK_SLASH, TOK_PERCENT,
    TOK_EQ, TOK_NE, TOK_LT, TOK_LE, TOK_GT, TOK_GE,
    TOK_AND, TOK_OR, TOK_NOT,
    TOK_LPAREN, TOK_RPAREN, TOK_COMMA, TOK_DOT
} GcTokenKind;
const char *gc_token_kind_name(GcTokenKind kind);

/* AST node kinds. */
typedef enum {
    AST_PROGRAM,
    AST_DATA_DIV,
    AST_DATA_ITEM,
    AST_KERNEL_SECTION,
    AST_KERNEL_DEF,
    AST_PARAM,
    AST_PROC_DIV,
    AST_STMT_LIST,
    AST_STMT_COMPUTE,
    AST_STMT_SET,
    AST_STMT_MOVE,
    AST_STMT_IF,
    AST_STMT_GPU_LOAD,
    AST_STMT_GPU_STORE,
    AST_STMT_GPU_DOT,
    AST_STMT_GPU_REDUCE,
    AST_STMT_GPU_SYNC,
    AST_STMT_GOBACK,
    AST_EXPR_LITERAL,
    AST_EXPR_IDENT,
    AST_EXPR_PROGRAM_ID,
    AST_EXPR_LANE_ID,
    AST_EXPR_BINARY,
    AST_EXPR_UNARY
} GcAstKind;

typedef struct GcAstNode GcAstNode;

struct GcAstNode {
    GcAstKind kind;
    int line;
    int column;
    int n_children;
    int cap_children;
    GcAstNode **children;
    union {
        struct {
            char *program_name;
            GcAstNode *data_div;
            GcAstNode *kernel_sec;
            GcAstNode *proc_div;
        } program;
        struct {
            int level;
            char *name;
            char *pic;
            char *usage;
            int occurs;
            GcAstNode *value;
        } data_item;
        struct {
            char *name;
            int n_params;
            GcAstNode **params;
        } kernel;
        struct {
            char *name;
            int is_pointer;
            char *type_name;
        } param;
        struct {
            GcAstNode *lhs;
            GcAstNode *rhs;
        } assign;
        struct {
            GcAstNode *cond;
            GcAstNode *then_body;
            GcAstNode *else_body;
        } ifstmt;
        struct {
            GcAstNode *ptr;
            GcAstNode *offsets;
            GcAstNode *shape;
            GcAstNode *mask;
            GcAstNode *other;
            GcAstNode *dest;
        } memop;
        struct {
            GcTokenKind op;
            int axis;
        } reduce;
        struct {
            GcTokenKind lit_kind;
            double float_val;
            char *str_val;
            long long int_val;
        } literal;
        struct {
            char *name;
        } ident;
        struct {
            int axis;
        } program_id;
        struct {
            GcTokenKind op;
            GcAstNode *left;
            GcAstNode *right;
        } binary;
        struct {
            GcTokenKind op;
            GcAstNode *operand;
        } unary;
    } u;
};

GcAstNode *gc_ast_new(GcArena *a, GcAstKind kind, int line, int column);
void gc_ast_add_child(GcArena *a, GcAstNode *parent, GcAstNode *child);
const char *gc_ast_kind_name(GcAstKind kind);
void gc_ast_print(const GcAstNode *n, int indent, FILE *out);

#ifdef __cplusplus
}
#endif

#endif /* GC_AST_H */
