TRUNCATE TABLE 
    categorias,
	clientes,
	comanda_contadores,
	comanda_item_complementos,
	comanda_itens,
	comandas,
	complementos,
	configuracoes_estabelecimento,
	estabelecimentos,
	eventos_comanda,
	grupos_complementos,
	mesas,
	pagamentos,
	produto_grupos_complementos,
	produto_variacoes,
	produtos,
	sessoes_caixa,
	usuarios 
RESTART IDENTITY CASCADE;

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Estabelecimento
INSERT INTO estabelecimentos (id, nome) VALUES (1, 'Meu Restaurante');

-- 2. Usuário Admin (Senha: admin)
INSERT INTO usuarios (id, estabelecimento_id, nome, email, senha_hash, perfil) 
VALUES (1, 1, 'Administrador', 'admin@teste.com', crypt('admin', gen_salt('bf')), 'admin');