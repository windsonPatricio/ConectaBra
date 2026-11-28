-- =============================================
-- CONECTAOBRA
-- V3 - Cadastro inicial de categorias
-- =============================================

INSERT INTO categorias_servico (nome, descricao, ativa)
SELECT dados.nome, dados.descricao, TRUE
FROM (VALUES

    ('Pedreiro',
     'Serviços de alvenaria, reboco e construção.'),

    ('Eletricista',
     'Instalações e manutenção elétrica.'),

    ('Encanador',
     'Instalações e reparos hidráulicos.'),

    ('Pintor',
     'Pintura residencial e comercial, interna e externa.'),

    ('Marceneiro',
     'Fabricação, montagem e reparo de móveis.'),

    ('Gesseiro',
     'Instalação de forros, sancas e acabamentos em gesso.'),

    ('Serralheiro',
     'Fabricação e manutenção de portões, grades e estruturas metálicas.'),

    ('Telhadista',
     'Instalação e manutenção de telhados.')

) AS dados(nome, descricao)

WHERE NOT EXISTS (
    SELECT 1
    FROM categorias_servico categoria
    WHERE LOWER(categoria.nome) = LOWER(dados.nome)
);