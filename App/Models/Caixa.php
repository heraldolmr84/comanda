<?php
namespace App\Models;

use Core\Database;

class Caixa
{
    private $db;

    public function __construct()
    {
        $this->db = Database::getInstance();
    }

    // Verifica se o caixa está aberto
    public function getSessaoAberta()
    {
        $stmt = $this->db->prepare("SELECT * FROM sessoes_caixa WHERE estabelecimento_id = 1 AND status = 'aberto' LIMIT 1");
        $stmt->execute();
        return $stmt->fetch();
    }

    public function abrir($usuario_id, $valor_cover, $aplicar_taxa)
    {
        $stmt = $this->db->prepare("
            INSERT INTO sessoes_caixa (estabelecimento_id, usuario_abertura_id, valor_cover, aplicar_taxa) 
            VALUES (1, :usuario, :cover, :taxa)
        ");
        return $stmt->execute([
            'usuario' => $usuario_id,
            'cover' => $valor_cover,
            'taxa' => $aplicar_taxa ? 'true' : 'false'
        ]);
    }

    public function fechar($sessao_id, $usuario_id)
    {
        $stmt = $this->db->prepare("
            UPDATE sessoes_caixa 
            SET status = 'fechado', data_fechamento = now(), usuario_fechamento_id = :usuario 
            WHERE id = :id
        ");
        return $stmt->execute(['id' => $sessao_id, 'usuario' => $usuario_id]);
    }

    // Lista todas as sessões de caixa (abertas e fechadas) com nomes dos operadores
    public function listarSessoes($estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            SELECT s.*, 
                   ua.nome AS usuario_abertura_nome, 
                   uf.nome AS usuario_fechamento_nome
            FROM sessoes_caixa s
            LEFT JOIN usuarios ua ON ua.id = s.usuario_abertura_id
            LEFT JOIN usuarios uf ON uf.id = s.usuario_fechamento_id
            WHERE s.estabelecimento_id = :estab
            ORDER BY s.id DESC
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        return $stmt->fetchAll();
    }

    public function buscarPorId($id)
    {
        $stmt = $this->db->prepare("SELECT * FROM sessoes_caixa WHERE id = :id");
        $stmt->execute(['id' => $id]);
        return $stmt->fetch();
    }

    // Reabre uma sessão fechada
    public function reabrir($sessao_id)
    {
        $stmt = $this->db->prepare("
            UPDATE sessoes_caixa 
            SET status = 'aberto', data_fechamento = NULL, usuario_fechamento_id = NULL 
            WHERE id = :id AND status = 'fechado'
        ");
        return $stmt->execute(['id' => $sessao_id]);
    }
}