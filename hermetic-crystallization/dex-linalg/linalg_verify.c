#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <ctype.h>

/* Zero-dependency C11 mini-Scheme evaluator & Chapter 3 formula verifier */

typedef enum { VAL_NUM, VAL_BOOL, VAL_NIL, VAL_PAIR, VAL_SYM, VAL_PRIM, VAL_CLOSURE } ValType;

typedef struct Val Val;
typedef struct Env Env;

typedef Val *(*PrimFn)(Val *args);

struct Val {
    ValType type;
    union {
        double num;
        int boolean;
        struct { Val *car; Val *cdr; } pair;
        char *sym;
        PrimFn prim;
        struct { Val *params; Val *body; Env *env; } clos;
    } u;
};

struct Env {
    char *name;
    Val *val;
    Env *next;
};

static Val *make_num(double x) {
    Val *v = calloc(1, sizeof(Val));
    v->type = VAL_NUM;
    v->u.num = x;
    return v;
}

static Val *make_bool(int b) {
    Val *v = calloc(1, sizeof(Val));
    v->type = VAL_BOOL;
    v->u.boolean = b ? 1 : 0;
    return v;
}

static Val *NIL_VAL;

static Val *cons(Val *a, Val *d) {
    Val *v = calloc(1, sizeof(Val));
    v->type = VAL_PAIR;
    v->u.pair.car = a;
    v->u.pair.cdr = d;
    return v;
}

static Val *make_sym(const char *s) {
    Val *v = calloc(1, sizeof(Val));
    v->type = VAL_SYM;
    v->u.sym = strdup(s);
    return v;
}

static Val *make_prim(PrimFn fn) {
    Val *v = calloc(1, sizeof(Val));
    v->type = VAL_PRIM;
    v->u.prim = fn;
    return v;
}

static Val *make_clos(Val *params, Val *body, Env *env) {
    Val *v = calloc(1, sizeof(Val));
    v->type = VAL_CLOSURE;
    v->u.clos.params = params;
    v->u.clos.body = body;
    v->u.clos.env = env;
    return v;
}

static Env *env_extend(Env *env, const char *name, Val *val) {
    Env *e = calloc(1, sizeof(Env));
    e->name = strdup(name);
    e->val = val;
    e->next = env;
    return e;
}

static Val *env_lookup(Env *env, const char *name) {
    for (Env *e = env; e; e = e->next) {
        if (strcmp(e->name, name) == 0) return e->val;
    }
    fprintf(stderr, "Unbound symbol: %s\n", name);
    exit(2);
}

static int val_equal(Val *a, Val *b) {
    if (a->type != b->type) return 0;
    switch (a->type) {
        case VAL_NUM: return fabs(a->u.num - b->u.num) < 1e-12;
        case VAL_BOOL: return a->u.boolean == b->u.boolean;
        case VAL_NIL: return 1;
        case VAL_SYM: return strcmp(a->u.sym, b->u.sym) == 0;
        case VAL_PAIR: return val_equal(a->u.pair.car, b->u.pair.car) && val_equal(a->u.pair.cdr, b->u.pair.cdr);
        default: return a == b;
    }
}

static Val *prim_add(Val *a) {
    double s = 0.0;
    for (; a->type == VAL_PAIR; a = a->u.pair.cdr) s += a->u.pair.car->u.num;
    return make_num(s);
}
static Val *prim_sub(Val *a) {
    double x = a->u.pair.car->u.num;
    if (a->u.pair.cdr->type == VAL_NIL) return make_num(-x);
    for (a = a->u.pair.cdr; a->type == VAL_PAIR; a = a->u.pair.cdr) x -= a->u.pair.car->u.num;
    return make_num(x);
}
static Val *prim_mul(Val *a) {
    double p = 1.0;
    for (; a->type == VAL_PAIR; a = a->u.pair.cdr) p *= a->u.pair.car->u.num;
    return make_num(p);
}
static Val *prim_div(Val *a) {
    double x = a->u.pair.car->u.num;
    for (a = a->u.pair.cdr; a->type == VAL_PAIR; a = a->u.pair.cdr) x /= a->u.pair.car->u.num;
    return make_num(x);
}
static Val *prim_sqrt(Val *a) { return make_num(sqrt(a->u.pair.car->u.num)); }
static Val *prim_abs(Val *a)  { return make_num(fabs(a->u.pair.car->u.num)); }
static Val *prim_eq_num(Val *a) { return make_bool(fabs(a->u.pair.car->u.num - a->u.pair.cdr->u.pair.car->u.num) < 1e-12); }
static Val *prim_equal(Val *a) { return make_bool(val_equal(a->u.pair.car, a->u.pair.cdr->u.pair.car)); }
static Val *prim_car(Val *a) { return a->u.pair.car->u.pair.car; }
static Val *prim_cdr(Val *a) { return a->u.pair.car->u.pair.cdr; }
static Val *prim_cons(Val *a) { return cons(a->u.pair.car, a->u.pair.cdr->u.pair.car); }
static Val *prim_list(Val *a) { return a; }
static Val *prim_list_ref(Val *a) {
    Val *lst = a->u.pair.car;
    int idx = (int)a->u.pair.cdr->u.pair.car->u.num;
    for (int i = 0; i < idx; i++) lst = lst->u.pair.cdr;
    return lst->u.pair.car;
}

static void skip_ws(const char **p) {
    while (**p) {
        if (isspace((unsigned char)**p)) { (*p)++; continue; }
        if (**p == ';') { while (**p && **p != '\n') (*p)++; continue; }
        break;
    }
}

static Val *read_expr(const char **p);

static Val *read_list(const char **p) {
    skip_ws(p);
    if (**p == ')') { (*p)++; return NIL_VAL; }
    Val *car = read_expr(p);
    Val *cdr = read_list(p);
    return cons(car, cdr);
}

static Val *read_expr(const char **p) {
    skip_ws(p);
    if (!**p) return NULL;
    if (**p == '(') { (*p)++; return read_list(p); }
    if (**p == '\'') { (*p)++; return cons(make_sym("quote"), cons(read_expr(p), NIL_VAL)); }
    char buf[256];
    int n = 0;
    while (**p && !isspace((unsigned char)**p) && **p != '(' && **p != ')' && **p != ';') {
        if (n < 255) buf[n++] = **p;
        (*p)++;
    }
    buf[n] = '\0';
    if (strcmp(buf, "#t") == 0) return make_bool(1);
    if (strcmp(buf, "#f") == 0) return make_bool(0);
    char *endptr = NULL;
    double d = strtod(buf, &endptr);
    if (*buf != '\0' && *endptr == '\0') return make_num(d);
    return make_sym(buf);
}

static Val *eval(Val *expr, Env **env);

static Val *eval_list(Val *lst, Env *env) {
    if (lst->type == VAL_NIL) return NIL_VAL;
    return cons(eval(lst->u.pair.car, &env), eval_list(lst->u.pair.cdr, env));
}

static Val *eval_seq(Val *seq, Env *env) {
    Val *res = NIL_VAL;
    for (; seq->type == VAL_PAIR; seq = seq->u.pair.cdr) {
        res = eval(seq->u.pair.car, &env);
    }
    return res;
}

static Val *eval(Val *expr, Env **env) {
    if (expr->type == VAL_NUM || expr->type == VAL_BOOL || expr->type == VAL_NIL) return expr;
    if (expr->type == VAL_SYM) return env_lookup(*env, expr->u.sym);
    Val *op = expr->u.pair.car;
    Val *args = expr->u.pair.cdr;
    if (op->type == VAL_SYM) {
        if (strcmp(op->u.sym, "quote") == 0) return args->u.pair.car;
        if (strcmp(op->u.sym, "if") == 0) {
            Val *cond = eval(args->u.pair.car, env);
            int truthy = !(cond->type == VAL_BOOL && cond->u.boolean == 0);
            return truthy ? eval(args->u.pair.cdr->u.pair.car, env)
                          : eval(args->u.pair.cdr->u.pair.cdr->u.pair.car, env);
        }
        if (strcmp(op->u.sym, "lambda") == 0) {
            return make_clos(args->u.pair.car, args->u.pair.cdr, *env);
        }
        if (strcmp(op->u.sym, "define") == 0) {
            Val *target = args->u.pair.car;
            if (target->type == VAL_SYM) {
                Val *v = eval(args->u.pair.cdr->u.pair.car, env);
                *env = env_extend(*env, target->u.sym, v);
                return v;
            } else {
                Val *fn = make_clos(target->u.pair.cdr, args->u.pair.cdr, *env);
                *env = env_extend(*env, target->u.pair.car->u.sym, fn);
                fn->u.clos.env = *env;
                return fn;
            }
        }
    }
    Val *fn = eval(op, env);
    Val *ev_args = eval_list(args, *env);
    if (fn->type == VAL_PRIM) return fn->u.prim(ev_args);
    Env *new_env = fn->u.clos.env;
    Val *p = fn->u.clos.params;
    Val *a = ev_args;
    while (p->type == VAL_PAIR && a->type == VAL_PAIR) {
        new_env = env_extend(new_env, p->u.pair.car->u.sym, a->u.pair.car);
        p = p->u.pair.cdr;
        a = a->u.pair.cdr;
    }
    /* Support self-recursion in inner defines by patching env */
    return eval_seq(fn->u.clos.body, new_env);
}

static Env *init_env(void) {
    Env *e = NULL;
    e = env_extend(e, "+", make_prim(prim_add));
    e = env_extend(e, "-", make_prim(prim_sub));
    e = env_extend(e, "*", make_prim(prim_mul));
    e = env_extend(e, "/", make_prim(prim_div));
    e = env_extend(e, "sqrt", make_prim(prim_sqrt));
    e = env_extend(e, "abs", make_prim(prim_abs));
    e = env_extend(e, "=", make_prim(prim_eq_num));
    e = env_extend(e, "equal?", make_prim(prim_equal));
    e = env_extend(e, "car", make_prim(prim_car));
    e = env_extend(e, "cdr", make_prim(prim_cdr));
    e = env_extend(e, "cons", make_prim(prim_cons));
    e = env_extend(e, "list", make_prim(prim_list));
    e = env_extend(e, "list-ref", make_prim(prim_list_ref));
    return e;
}

static char *read_file(const char *path) {
    FILE *f = fopen(path, "rb");
    if (!f) { perror(path); exit(1); }
    fseek(f, 0, SEEK_END);
    long len = ftell(f);
    fseek(f, 0, SEEK_SET);
    char *buf = malloc((size_t)len + 1);
    if (fread(buf, 1, (size_t)len, f) != (size_t)len) { perror("fread"); exit(1); }
    buf[len] = '\0';
    fclose(f);
    return buf;
}

int main(void) {
    NIL_VAL = calloc(1, sizeof(Val));
    NIL_VAL->type = VAL_NIL;
    Env *env = init_env();

    char *src = read_file("artifacts/file_generation/ttl=63d/output/linalg_photo.scm");
    const char *p = src;
    while (1) {
        Val *e = read_expr(&p);
        if (!e) break;
        eval(e, &env);
    }

    const char *tests =
        "(define a (make-vec '(3.0 4.0)))"
        "(define b (make-vec '(1.0 -2.0)))"
        "(define norm_a (vnorm a 2))"
        "(define ab0 ((vadd a b) 0))"
        "(define ab1 ((vadd a b) 1))"
        "(define ca0 ((vscale 2.5 a) 0))"
        "(define ca1 ((vscale 2.5 a) 1))"
        "(define e00 (standard-basis '(0 0)))"
        "(define e11 (standard-basis '(1 1)))"
        "(define bell (vscale (/ 1.0 (sqrt 2.0)) (vadd e00 e11)))"
        "(define bell00 (bell '(0 0)))"
        "(define bell01 (bell '(0 1)))"
        "(define bell10 (bell '(1 0)))"
        "(define bell11 (bell '(1 1)))"
        "(define bell_norm (+ (* bell00 bell00) (* bell01 bell01) (* bell10 bell10) (* bell11 bell11)))"
        "(define bell_det (- (* bell00 bell11) (* bell01 bell10)))"
        "(define u (lambda (r c) (if (= r 0) (if (= c 0) 0.0 1.0) (if (= c 0) 1.0 0.0))))"
        "(define v (lambda (r c) (if (= r 0) (if (= c 0) 1.0 0.0) (if (= c 0) 0.0 -1.0))))"
        "(define lhs ((matvec (matmul u v 2) a 2) 0))"
        "(define rhs ((matvec u (matvec v a 2) 2) 0))"
        "(define lin_lhs ((matvec u (vadd a b) 2) 0))"
        "(define lin_rhs ((vadd (matvec u a 2) (matvec u b 2)) 0))"
        "(define id00 (identity-mat 0 0))"
        "(define id01 (identity-mat 0 1))";

    p = tests;
    while (1) {
        Val *e = read_expr(&p);
        if (!e) break;
        eval(e, &env);
    }

    double norm_a = env_lookup(env, "norm_a")->u.num;
    double ab0 = env_lookup(env, "ab0")->u.num;
    double ab1 = env_lookup(env, "ab1")->u.num;
    double ca0 = env_lookup(env, "ca0")->u.num;
    double ca1 = env_lookup(env, "ca1")->u.num;
    double bell00 = env_lookup(env, "bell00")->u.num;
    double bell01 = env_lookup(env, "bell01")->u.num;
    double bell10 = env_lookup(env, "bell10")->u.num;
    double bell11 = env_lookup(env, "bell11")->u.num;
    double bell_norm = env_lookup(env, "bell_norm")->u.num;
    double bell_det = env_lookup(env, "bell_det")->u.num;
    double lhs = env_lookup(env, "lhs")->u.num;
    double rhs = env_lookup(env, "rhs")->u.num;
    double lin_lhs = env_lookup(env, "lin_lhs")->u.num;
    double lin_rhs = env_lookup(env, "lin_rhs")->u.num;
    double id00 = env_lookup(env, "id00")->u.num;
    double id01 = env_lookup(env, "id01")->u.num;

    printf("vnorm((3,4)) = %.6f (residual=%.2e)\n", norm_a, fabs(norm_a - 5.0));
    printf("vadd((3,4),(1,-2)) = (%.1f, %.1f)\n", ab0, ab1);
    printf("vscale(2.5,(3,4)) = (%.1f, %.1f)\n", ca0, ca1);
    printf("bell = (%.6f, %.6f, %.6f, %.6f), ||bell||^2 = %.6f (residual=%.2e), det = %.6f (entangled=%s)\n",
           bell00, bell01, bell10, bell11, bell_norm, fabs(bell_norm - 1.0), bell_det,
           fabs(bell_det) > 1e-12 ? "true" : "false");
    printf("(UV)a[0] = %.6f, U(Va)[0] = %.6f (residual=%.2e)\n", lhs, rhs, fabs(lhs - rhs));
    printf("U(a+b)[0] = %.6f, (Ua+Ub)[0] = %.6f (residual=%.2e)\n", lin_lhs, lin_rhs, fabs(lin_lhs - lin_rhs));
    printf("I_2[0,0] = %.1f, I_2[0,1] = %.1f\n", id00, id01);

    int ok = fabs(norm_a - 5.0) < 1e-12 &&
             fabs(bell_norm - 1.0) < 1e-12 &&
             fabs(bell_det - 0.5) < 1e-12 &&
             fabs(lhs - rhs) < 1e-12 &&
             fabs(lin_lhs - lin_rhs) < 1e-12 &&
             fabs(id00 - 1.0) < 1e-12 &&
             fabs(id01 - 0.0) < 1e-12;
    free(src);
    return ok ? 0 : 1;
}
