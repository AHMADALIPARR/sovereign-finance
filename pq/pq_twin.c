/* Local defensive reference harness. No networking or private key export. */
#include <openssl/evp.h>
#include <openssl/crypto.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#define ML_LEN 3309u
#define SL_LEN 16224u
#define MAN_LEN 112u
struct state { uint64_t epoch, seq; unsigned q; unsigned char prev[32]; };
struct manifest { uint64_t epoch, seq, from, to; unsigned char artifact[32], prev[32]; };
static void be64(unsigned char *p, uint64_t n) { for (int i=7;i>=0;--i) { p[i]=(unsigned char)n; n>>=8; } }
static void encode(const struct manifest *m,unsigned char out[MAN_LEN]) {
    memcpy(out,"PQTWIN01",8); be64(out+8,m->epoch); be64(out+16,m->seq); be64(out+24,m->from); be64(out+32,m->to);
    memcpy(out+40,m->artifact,32); memcpy(out+72,m->prev,32); memcpy(out+104,"POLICY01",8);
}
static int digest(const void *p,size_t n,unsigned char out[32]) { size_t k=0; return EVP_Q_digest(NULL,"SHA256",NULL,p,n,out,&k)==1 && k==32; }
static EVP_PKEY *keygen(const char *name) {
    EVP_PKEY_CTX *ctx=EVP_PKEY_CTX_new_from_name(NULL,name,NULL); EVP_PKEY *k=NULL;
    if (!ctx || EVP_PKEY_keygen_init(ctx)!=1 || EVP_PKEY_generate(ctx,&k)!=1) { EVP_PKEY_free(k); k=NULL; }
    EVP_PKEY_CTX_free(ctx); return k;
}
static int sign_msg(EVP_PKEY *k,const unsigned char *m,size_t n,unsigned char *s,size_t expected) {
    EVP_MD_CTX *ctx=EVP_MD_CTX_new(); size_t len=expected;
    int ok=ctx && EVP_DigestSignInit_ex(ctx,NULL,NULL,NULL,NULL,k,NULL)==1 && EVP_DigestSign(ctx,s,&len,m,n)==1 && len==expected;
    EVP_MD_CTX_free(ctx); return ok;
}
static int verify_msg(EVP_PKEY *k,const unsigned char *m,size_t n,const unsigned char *s,size_t len) {
    EVP_MD_CTX *ctx=EVP_MD_CTX_new();
    int ok=ctx && EVP_DigestVerifyInit_ex(ctx,NULL,NULL,NULL,NULL,k,NULL)==1 && EVP_DigestVerify(ctx,s,len,m,n)==1;
    EVP_MD_CTX_free(ctx); return ok;
}
static int route(unsigned s) { static const int r[]={2,3,4,5,1,5}; return s<6?r[s]:-1; }
static int bit(int x) { return x==0 || x==1; }
static int nand(int a,int b) { return !(a&&b); }
static int and_nand(int a,int b) { int t=nand(a,b);return nand(t,t); }
static int native(int a,int e,int p) { return bit(a)&&bit(e)&&bit(p)&&a&&e&&p; }
static int twin(int a,int e,int p) { return bit(a)&&bit(e)&&bit(p)&&and_nand(and_nand(a,e),p); }
/* vm_ok is a TEST FIXTURE input. A production adapter must obtain a real verdict. */
static int admit(struct state *st,const struct manifest *m,const void *artifact,size_t n,EVP_PKEY *ml,EVP_PKEY *sl,const unsigned char *s1,const unsigned char *s2,int a,int e,int vm_ok) {
    unsigned char wire[MAN_LEN],hash[32],next_prev[32]; encode(m,wire);
    int temporal=st->seq!=UINT64_MAX && st->q<6 && m->epoch==st->epoch && m->seq==st->seq+1 && m->from==st->q && m->to==(uint64_t)route(st->q) && CRYPTO_memcmp(m->prev,st->prev,32)==0;
    int integrity=digest(artifact,n,hash)&&CRYPTO_memcmp(hash,m->artifact,32)==0;
    int auth=verify_msg(ml,wire,sizeof wire,s1,ML_LEN)&&verify_msg(sl,wire,sizeof wire,s2,SL_LEN);
    int p=temporal&&integrity&&auth&&vm_ok==1;
    if (!native(a,e,p)||!twin(a,e,p)||!digest(wire,sizeof wire,next_prev)) return 0;
    st->seq=m->seq; st->q=(unsigned)m->to; memcpy(st->prev,next_prev,32); return 1;
}
#define CHECK(x) do { if(!(x)) {fprintf(stderr,"FAIL line %d: %s\n",__LINE__,#x); goto done;} } while(0)
static int unchanged(const struct state *a,const struct state *b) { return a->epoch==b->epoch && a->seq==b->seq && a->q==b->q && CRYPTO_memcmp(a->prev,b->prev,32)==0; }
int main(void) {
    int status=1, cases=0, accepted=0; EVP_PKEY *ml=keygen("ML-DSA-65"),*sl=keygen("SLH-DSA-SHA2-192s");
    unsigned char wire[MAN_LEN],s1[ML_LEN],s2[SL_LEN]; const unsigned char fixture[]="synthetic ELF fixture (not executable)";
    struct state st={.epoch=1,.seq=0,.q=0}, before=st; struct manifest m={.epoch=1,.seq=1,.from=0,.to=2};
    CHECK(ml && sl); CHECK(digest(fixture,sizeof fixture,m.artifact)); encode(&m,wire);
    CHECK(sign_msg(ml,wire,sizeof wire,s1,sizeof s1)); CHECK(sign_msg(sl,wire,sizeof wire,s2,sizeof s2));
    printf("ML-DSA-65 signature=%zu; SLH-DSA-SHA2-192s signature=%zu\n",sizeof s1,sizeof s2);
    for(unsigned q=0;q<6;q++) for(int a=0;a<2;a++) for(int e=0;e<2;e++) for(int p=0;p<2;p++) {
        int n=native(a,e,p),t=twin(a,e,p); int next=n?route(q):(int)q;
        CHECK(n==t && n==(a&&e&&p)); CHECK(next==(a&&e&&p?route(q):(int)q)); cases++;accepted+=n;
    }
    CHECK(cases==48 && accepted==6); printf("BOOLEAN_CASES=%d ADMIT=%d DENY=%d\n",cases,accepted,cases-accepted);
    CHECK(!admit(&st,&m,fixture,sizeof fixture,ml,sl,s1,s2,0,1,1)&&unchanged(&st,&before));
    CHECK(!admit(&st,&m,fixture,sizeof fixture,ml,sl,s1,s2,1,0,1)&&unchanged(&st,&before));
    CHECK(!admit(&st,&m,fixture,sizeof fixture,ml,sl,s1,s2,1,1,0)&&unchanged(&st,&before));
    CHECK(!admit(&st,&m,"other",5,ml,sl,s1,s2,1,1,1)&&unchanged(&st,&before));
    s1[0]^=1; CHECK(!admit(&st,&m,fixture,sizeof fixture,ml,sl,s1,s2,1,1,1)&&unchanged(&st,&before)); s1[0]^=1;
    s2[0]^=1; CHECK(!admit(&st,&m,fixture,sizeof fixture,ml,sl,s1,s2,1,1,1)&&unchanged(&st,&before)); s2[0]^=1;
    CHECK(admit(&st,&m,fixture,sizeof fixture,ml,sl,s1,s2,1,1,1)&&st.q==2&&st.seq==1);
    before=st; CHECK(!admit(&st,&m,fixture,sizeof fixture,ml,sl,s1,s2,1,1,1)&&unchanged(&st,&before));
    puts("SYNTHETIC_POLICY_FIXTURES=PASS\nREPLAY_REJECTED=1\nPQTWIN_REFERENCE_OK=1"); status=0;
 done: EVP_PKEY_free(ml); EVP_PKEY_free(sl); return status;
}
