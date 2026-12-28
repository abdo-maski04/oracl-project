-- Contrôle dans la session reporting, sans retourner de données client.
declare
 n number;
begin
 select count(*) into n from all_tab_columns
  where owner='APP_OWNER1' and table_name='V_REPORT_CLIENTS_ANONYMES';
 if n<>1 then raise_application_error(-20051,'Projection client a revoir'); end if;
 select count(*) into n from all_tab_columns
  where owner='APP_OWNER1' and table_name='V_REPORT_CLIENTS_ANONYMES' and column_name='ID_CLIENT';
 if n<>1 then raise_application_error(-20052,'ID_CLIENT attendu seul'); end if;
 select count(*) into n from session_privs
 where privilege like '% ANY %' or privilege in ('UNLIMITED TABLESPACE','CREATE TABLE','CREATE PROCEDURE');
 if n>0 then raise_application_error(-20053,'Privilèges effectifs à revoir'); end if;
 select count(*) into n from all_objects where owner='APP_OWNER1' and object_type='TABLE'
 and object_name in ('CLIENTS','COMMANDES','LIGNES_COMMANDE','PRODUITS','CATEGORIES');
 if n>0 then raise_application_error(-20054,'Tables directement visibles'); end if;
end;
/
prompt FIN_CONFIDENTIALITE
