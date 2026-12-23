% ELF register: exact Integer accounting via ElfExact.hs (no str2double),
% plus actual canonical binary bytes bound via ELF_BIN.
[status, out] = system('ElfExact < ELF-REGISTER.tsv');
printf("elf_exact_status=%d elf_exact=%s", status, out);
fid = fopen(getenv('ELF_BIN'),'r');
magic = fread(fid,4,'uint8'); fseek(fid,0,'eof'); n = ftell(fid); fclose(fid);
printf("elf_magic=%02x%02x%02x%02x bytes=%d hex_digits=%d\n", magic, n, 2*n);
