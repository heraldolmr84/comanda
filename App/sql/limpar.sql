TRUNCATE TABLE 
    eventos_comanda, 
    configuracoes_estabelecimento, 
    pagamentos, 
    comanda_item_complementos, 
    comanda_itens, 
    comandas, 
    comanda_contadores, 
    clientes, 
    produto_grupos_complementos, 
    complementos, 
    grupos_complementos, 
    produto_variacoes, 
    produtos, 
    categorias, 
    mesas, 
    usuarios, 
    estabelecimentos 
RESTART IDENTITY CASCADE;

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Estabelecimento
INSERT INTO estabelecimentos (id, nome) VALUES (1, 'Meu Restaurante');

-- 2. Usuário Admin (Senha: admin)
INSERT INTO usuarios (id, estabelecimento_id, nome, email, senha_hash, perfil) 
VALUES (1, 1, 'Administrador', 'admin@teste.com', crypt('admin', gen_salt('bf')), 'admin');