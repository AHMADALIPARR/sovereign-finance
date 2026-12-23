% Bind Octave to actual ELF binary bytes, not TSV inventory.
fid=fopen(getenv('ELF_BIN'),'r'); magic=fread(fid,4,'uint8'); fseek(fid,0,'eof'); n=ftell(fid); fclose(fid);
printf("elf_magic=%02x%02x%02x%02x bytes=%d hex_digits=%d\n",magic,n,2*n);
