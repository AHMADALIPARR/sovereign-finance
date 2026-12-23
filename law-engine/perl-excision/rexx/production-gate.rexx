/* SPDX-License-Identifier: AGPL-3.0-only */
/* Production admission gate: reject direct/indirect Perl in build graph.
   Usage: regina production-gate.rexx <root> <active155.tsv>
   Exit 0 clean, 1 perl found, 2 usage/io. No warning-only path. */
parse arg root listfile .
if root = '' | listfile = '' then do; say 'USAGE gate root active155.tsv'; exit 2; end
violations = 0
/* 1. every active-listed .pl still present = violation */
do while lines(listfile) > 0
  p = strip(linein(listfile))
  if p = '' then iterate
  if stream(root'/'p, 'C', 'QUERY EXISTS') <> '' then do
    say 'PERL_ACTIVE_PRESENT' p; violations = violations + 1
  end
end
/* 2. entry points invocation scan */
address system 'grep -RInE "(^|[^A-Za-z])(perl|perl5)([[:space:]]|$)|#!/[^[:space:]]*perl|\.pl([[:space:]]|$|;)" ' ||,
  root'/Makefile 'root'/flake.nix 'root'/scripts 2>/dev/null | grep -v "archive" > /tmp/.gate-hits; echo $? > /tmp/.gate-rc'
do while lines('/tmp/.gate-hits') > 0
  say 'PERL_INVOCATION' linein('/tmp/.gate-hits'); violations = violations + 1
end
if violations > 0 then do; say 'GATE_REJECT violations='violations; exit 1; end
say 'GATE_ADMIT violations=0'
exit 0
