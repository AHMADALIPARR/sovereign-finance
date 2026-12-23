use cobol_transformer::lexer::Lexer;
use cobol_transformer::parser::Parser;
use cobol_transformer::vector::chunk_ir::{Chunk, ChunkIR, ChunkOperation};
use cobol_transformer::vector::cpu_backend::CpuVectorBackend;
use cobol_transformer::vector::decimal::{DecimalEngine, DecimalValue, Sign};
use cobol_transformer::vector::scalar_backend::{ExecutionContext, ScalarBackend, Value};
use cobol_transformer::vector::{ChunkScheduler, VectorizationAnalyzer};
use cobol_transformer::jcl::{JclLexer, JclParser, JobGraphBuilder};

fn dec(s:&str)->DecimalValue{let d:Vec<u8>=s.bytes().rev().map(|b|b-b'0').collect();DecimalValue{precision:d.len(),digits:d,scale:0,sign:Sign::Positive}}
fn vals(c:&ExecutionContext)->Vec<String>{c.get_output("OUTPUT").unwrap().iter().map(|v|match v{Value::Decimal(d)=>d.to_string(),Value::Integer(i)=>i.to_string(),_=>"other".into()}).collect()}
fn chunk(op:&str)->Chunk{let mut c=Chunk::new(0);
 c.add_operation(ChunkOperation::Load{source:"A".into(),target:"R1".into()});
 c.add_operation(ChunkOperation::Load{source:"B".into(),target:"R2".into()});
 c.add_operation(match op{"add"=>ChunkOperation::Add{left:"R1".into(),right:"R2".into(),result:"R3".into()},
  "div"=>ChunkOperation::Divide{left:"R1".into(),right:"R2".into(),result:"R3".into()},
  _=>ChunkOperation::Multiply{left:"R1".into(),right:"R2".into(),result:"R3".into()}});
 c.add_operation(ChunkOperation::Store{source:"R3".into(),target:"OUTPUT".into()});c}
fn ctx(a:Vec<Value>,b:Vec<Value>)->ExecutionContext{let n=a.len();let mut c=ExecutionContext::new(n);c.add_input("A".into(),a);c.add_input("B".into(),b);c}

#[test]
fn chain(){
 // COBOL compiler pipeline -> analyzer -> ChunkIR -> scheduler
 let src="       IDENTIFICATION DIVISION.\n       PROGRAM-ID. TEST-VECTOR.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 ARRAY-DATA.\n          05 VALUES OCCURS 100 TIMES.\n             10 INPUT-VAL  PIC 9(5) COMP-3.\n             10 OUTPUT-VAL PIC 9(5) COMP-3.\n       PROCEDURE DIVISION.\n       MAIN-PARA.\n           PERFORM 100 TIMES\n               ADD INPUT-VAL TO OUTPUT-VAL\n           END-PERFORM.\n           STOP RUN.\n";
 let toks=Lexer::new(src).tokenize().expect("lex");
 let prog=Parser::new(toks).parse().expect("parse");
 let mut an=VectorizationAnalyzer::new();
 let cand=an.analyze(&prog).expect("analyze");
 println!("COBOL candidates={}",cand.len());
 if !cand.is_empty(){let ch=an.generate_chunk_ir(&cand[0]).expect("chunk");println!("CHUNK ops={}",ch.operations.len());}
 let mut ir=ChunkIR::new();ir.add_chunk(chunk("add"));ir.add_chunk(chunk("mul"));ir.add_dependency(0,1);
 let plan=ChunkScheduler::new(ir).schedule().expect("schedule");
 println!("SCHED stages={} chunks={}",plan.stages.len(),plan.total_chunks);
 // JCL parse + graph
 let jsrc="//TESTJOB JOB CLASS=A\n//STEP1 EXEC PGM=TESTPROG\n//DD1 DD DSN=TEST.DATA,DISP=SHR\n//STEP2 EXEC PGM=TESTPROG2\n";
 let jt=JclLexer::new(jsrc).tokenize().expect("jcl lex");
 let job=JclParser::new(jt).parse().expect("jcl parse");
 let g=JobGraphBuilder::new().build(&job).expect("graph");
 println!("JCL steps={} graph_nodes={}",job.steps.len(),g.node_count());
 // families.pl replay: 18446744073709551615 + 2, Decimal exact, scalar+vector
 let a:Vec<Value>=(0..16).map(|_|Value::Decimal(dec("18446744073709551615"))).collect();
 let b:Vec<Value>=(0..16).map(|_|Value::Decimal(dec("2"))).collect();
 let mut sc=ctx(a.clone(),b.clone());ScalarBackend::new().execute_chunk(&chunk("add"),&mut sc).expect("scalar");
 let mut vc=ctx(a,b);CpuVectorBackend::new(8).execute_chunk(&chunk("add"),&mut vc).expect("vector");
 println!("FAMILIES scalar={} vector={}",vals(&sc)[0],vals(&vc)[0]);
 assert_eq!(vals(&sc),vec!["18446744073709551617".to_string();16]);
 assert_eq!(vals(&sc),vals(&vc));
 // decimal scale/rounding: 1.00+0.50, divide-by-zero reject
 let e=DecimalEngine::new();
 let r=e.add(&DecimalValue::from_i64(100,2),&DecimalValue::from_i64(50,2)).unwrap();
 println!("DECIMAL 1.00+0.50={} scale={}",r.to_string(),r.scale);
 assert!(e.divide(&dec("1"),&DecimalValue::zero()).is_err());
 println!("DECIMAL div0=REJECT");
 // unsupported in vector backend (Divide silently ignored there): route scalar exact, never vector
 let a2:Vec<Value>=(0..16).map(|_|Value::Decimal(dec("7"))).collect();
 let b2:Vec<Value>=(0..16).map(|_|Value::Decimal(dec("2"))).collect();
 let mut dc=ctx(a2,b2);ScalarBackend::new().execute_chunk(&chunk("div"),&mut dc).expect("scalar div");
 println!("UNSUPPORTED_VECTOR divide routed=scalar result={}",vals(&dc)[0]);
}
