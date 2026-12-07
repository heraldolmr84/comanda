<?php
namespace App\Models;

use Core\Database;

class Caixa {
    private $db;

    public function __construct() {
        $this->db = Database::getInstance();
    }

    // Verifica se o caixa está aberto
    public function getSessaoAberta() {
        $stmt = $this->db->prepare("SELECT * FROM sessoes_caixa WHERE estabelecimento_id = 1 AND status = 'aberto' LIMIT 1");
        $stmt->execute();
        return $stmt->fetch();
    }

    public function abrir($usuario_id, $valor_cover, $aplicar_taxa) {
        $stmt = $this->db->prepare("
            INSERT INTO sessoes_caixa (estabelecimento_id, usuario_abertura_id, valor_cover, aplicar_taxa) 
            VALUES (1, :usuario, :cover, :taxa)
        ");
        return $stmt->execute([
            'usuario' => $usuario_id,
            'cover'   => $valor_cover,
            'taxa'    => $aplicar_taxa ? 'true' : 'false'
        ]);
    }

    public function fechar($sessao_id, $usuario_id) {
        $stmt = $this->db->prepare("
            UPDATE sessoes_caixa 
            SET status = 'fechado', data_fechamento = now(), usuario_fechamento_id = :usuario 
            WHERE id = :id
        ");
        return $stmt->execute(['id' => $sessao_id, 'usuario' => $usuario_id]);
    }
}