-- Ajusta o tipo da coluna UF para VARCHAR(2)

ALTER TABLE perfis_profissionais
    ALTER COLUMN uf TYPE VARCHAR(2)
    USING BTRIM(uf)::VARCHAR(2);