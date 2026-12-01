#include "httpd.h"
#include "http_protocol.h"
#include "http_config.h"
#include "apr_buckets.h"
#include "apr_strings.h"
#include "util_filter.h"

#define DOM_TWEAK_FILTER_NAME "DOM_TWEAK_INJECT"

typedef struct {
    const char *script_url;
    const char *inline_rules_json;
    int enabled;
} dom_tweak_cfg;

static void *create_dir_cfg(apr_pool_t *p, char *dir) {
    (void)dir;
    dom_tweak_cfg *cfg = apr_pcalloc(p, sizeof(dom_tweak_cfg));
    cfg->script_url = "/assets/dom-tweaker.js";
    cfg->inline_rules_json = "[]";
    cfg->enabled = 0;
    return cfg;
}

static const char *cmd_enable(cmd_parms *cmd, void *mconfig, int flag) {
    (void)cmd;
    dom_tweak_cfg *cfg = (dom_tweak_cfg *)mconfig;
    cfg->enabled = flag ? 1 : 0;
    return NULL;
}

static const char *cmd_script_url(cmd_parms *cmd, void *mconfig, const char *arg) {
    (void)cmd;
    dom_tweak_cfg *cfg = (dom_tweak_cfg *)mconfig;
    cfg->script_url = arg;
    return NULL;
}

static const char *cmd_rules_json(cmd_parms *cmd, void *mconfig, const char *arg) {
    (void)cmd;
    dom_tweak_cfg *cfg = (dom_tweak_cfg *)mconfig;
    cfg->inline_rules_json = arg;
    return NULL;
}

static const command_rec dom_tweak_cmds[] = {
    AP_INIT_FLAG("DomTweakEnabled", cmd_enable, NULL, OR_ALL,
                 "Enable or disable automatic DOM tweaker injection (On/Off)"),
    AP_INIT_TAKE1("DomTweakScriptUrl", cmd_script_url, NULL, OR_ALL,
                  "URL path to dom-tweaker.js"),
    AP_INIT_TAKE1("DomTweakRulesJson", cmd_rules_json, NULL, OR_ALL,
                  "JSON array of initial DomTweaker rules"),
    { NULL }
};

static apr_status_t dom_tweak_out_filter(ap_filter_t *f, apr_bucket_brigade *bb) {
    dom_tweak_cfg *cfg = ap_get_module_config(f->r->per_dir_config, &dom_tweak_module);

    if (!cfg || !cfg->enabled || !f->r->content_type ||
        ap_strcasecmp_match(f->r->content_type, "text/html") != 0) {
        ap_remove_output_filter(f);
        return ap_pass_brigade(f->next, bb);
    }

    /* Ensure Content-Length does not mismatch injected bytes */
    apr_table_unset(f->r->headers_out, "Content-Length");

    const char *snippet = apr_psprintf(
        f->r->pool,
        "\n<script src=\"%s\" defer></script>\n"
        "<script>(function(){function boot(){if(!window.DomTweaker)return setTimeout(boot,25);"
        "const rules=%s;for(const r of rules)window.DomTweaker.addRule(r);}"
        "if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',boot,{once:true});"
        "else boot();})();</script>\n",
        cfg->script_url,
        cfg->inline_rules_json
    );

    apr_bucket *b;
    for (b = APR_BRIGADE_FIRST(bb); b != APR_BRIGADE_SENTINEL(bb); b = APR_BUCKET_NEXT(b)) {
        if (APR_BUCKET_IS_EOS(b)) {
            apr_bucket *inj = apr_bucket_pool_create(snippet, strlen(snippet),
                                                     f->r->pool, f->c->bucket_alloc);
            APR_BUCKET_INSERT_BEFORE(b, inj);
            ap_remove_output_filter(f);
            break;
        }
    }

    return ap_pass_brigade(f->next, bb);
}

static void register_hooks(apr_pool_t *p) {
    (void)p;
    ap_register_output_filter(DOM_TWEAK_FILTER_NAME, dom_tweak_out_filter,
                            NULL, AP_FTYPE_CONTENT_SET);
}

AP_DECLARE_MODULE(dom_tweak) = {
    STANDARD20_MODULE_STUFF,
    create_dir_cfg,
    NULL,
    NULL,
    NULL,
    dom_tweak_cmds,
    register_hooks
};
