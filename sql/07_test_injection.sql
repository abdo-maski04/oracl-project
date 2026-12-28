-- Test de regression de la liaison, donnees synthetiques uniquement.
@@garde_projet.sql
spool preuves/04_securite/liaison_&stamp..lst create
declare
 procedure verifier(valeur varchar2, attendu number) is
   r sys_refcursor; id number; nom varchar2(100); n number:=0;
 begin
   rechercher_clients(valeur,r);
   loop
     fetch r into id,nom;
     exit when r%notfound;
     n:=n+1;
   end loop;
   close r;
   if n<>attendu then raise_application_error(-20061,'Filtre incorrect'); end if;
   dbms_output.put_line('PASS lignes='||n);
 end;
begin
 verifier('Client_000001',1);
 verifier('Nom''inexistant',0);
end;
/
spool off
exit success rollback
