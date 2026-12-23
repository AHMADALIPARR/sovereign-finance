/* SPDX-License-Identifier: AGPL-3.0-only */
/* Owner dispatch for migrated active155 classes. Perl invocation rejected. */
parse arg cls cmd
if cls = 'PERL' | pos('perl', translate(cmd)) > 0 then do; say 'REJECT perl'; exit 1; end
select
  when cls = 'REXX' | cls = 'COBOL' | cls = 'SF' | cls = 'CARTO' | cls = 'retire-no-runtime'
    then do; say 'OWNER' cls; exit 0; end
  otherwise do; say 'REJECT unknown-class' cls; exit 1; end
end
