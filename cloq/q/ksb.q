/ KSB+ envelope subset and CLOQ binary64 transport.
.cloq.require:{[p;msg] if[not p;'msg];1b};
.cloq.u:{256 sv "j"$x};
.cloq.u16:{[x] .cloq.require[(0<=x)&x<=65535;"u16 range"]; -2#0x0 vs "j"$x};
.cloq.u32:{[x] .cloq.require[(0<=x)&x<=4294967295;"u32 range"]; -4#0x0 vs "j"$x};
.cloq.f64:{[x] .cloq.require[-9h=type x;"float type"];0x0 vs x};
.cloq.fdec:{[x] .cloq.require[8=count x;"float length"]; first first (enlist 8;enlist "f")1:x};
.cloq.exp:{[x] ((.cloq.u 2#x) div 16) mod 2048};
.cloq.finite:{[x] 2047<>.cloq.exp .cloq.f64 x};
.cloq.zero:{[x] (0x0000000000000000~0x0 vs x)|(0x8000000000000000~0x0 vs x)};
/ Bitwise xor on 32-bit unsigned values held in a long.
.cloq.xor:{[a;b] 2 sv "j"$((0b vs a)<>0b vs b)};
.cloq.crcstep:{[x] $[1=x mod 2;.cloq.xor[x div 2;3988292384];x div 2]};
.cloq.crct:{ .cloq.crcstep/[8;x]} each til 256;
.cloq.crcacc:{[a;b] .cloq.xor[a div 256;.cloq.crct (.cloq.xor[a;"j"$b]) mod 256]};
.cloq.crc:{.cloq.xor[4294967295; .cloq.crcacc/[4294967295;x]]};
.cloq.wrap:{[p] .cloq.require[16777216>=count p;"payload limit"]; 0x4b53422b0001001400000000,.cloq.u32[count p],.cloq.u32[.cloq.crc p],p};
.cloq.unwrap:{[b]
 .cloq.require[20<=count b;"truncated header"];
 .cloq.require[0x4b53422b0001001400000000~12#b;"header"];
 n:.cloq.u 4#12_b;
 .cloq.require[16777216>=n;"payload limit"];
 .cloq.require[(20+n)=count b;"length"];
 p:20_b;
 .cloq.require[(.cloq.u 4#16_b)=.cloq.crc p;"checksum"];
 p};
.cloq.words:{[b]
 .cloq.require[0=(count b) mod 8;"word length"];
 .cloq.fdec each (8*til ((count b) div 8)) _ b};
.cloq.request:{[b]
 p:.cloq.unwrap b;
 .cloq.require[8<=count p;"short request"];
 .cloq.require[0x434c4131~4#p;"request magic"];
 n:.cloq.u 4#4_p;
 .cloq.require[(1<=n)&n<=32;"dimension"];
 .cloq.require[(8+(8*n*n)+8*n)=count p;"request size"];
 w:.cloq.words 8_p;
 .cloq.require[all .cloq.finite each w;"nonfinite input"];
 a:(n*til n) _ (n*n)#w;
 (a;(-n)#w)};
.cloq.response:{[x] .cloq.wrap[0x434c5831,.cloq.u32[count x],raze .cloq.f64 each x]};
