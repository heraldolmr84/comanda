<?php
namespace App\Models;

use Core\Database;

class Complemento
{
    private $db;

    public function __construct()
    {
        $this->db = Database::getInstance();
    }

    // Busca todos os grupos e seus itens
    // Busca todos os grupos e seus itens (com regra_calculo e obrigatorio corretos)
    public function listarTudo($estabelecimento_id = 1)
    {
        $stmt = $this->db->prepare("
            SELECT g.id, g.nome, g.min_escolhas, g.max_escolhas, g.obrigatorio, g.regra_calculo,
                   c.id AS complemento_id, c.nome AS complemento_nome, c.preco_adicional
            FROM grupos_complementos g
            LEFT JOIN complementos c ON c.grupo_id = g.id AND c.excluido_em IS NULL
            WHERE g.estabelecimento_id = :estab AND g.excluido_em IS NULL
            ORDER BY g.id, c.id
        ");
        $stmt->execute(['estab' => $estabelecimento_id]);
        $rows = $stmt->fetchAll();

        $grupos = [];
        foreach ($rows as $row) {
            if (!isset($grupos[$row['id']])) {
                $grupos[$row['id']] = [
                    'id' => $row['id'],
                    'nome' => $row['nome'],
                    'min' => $row['min_escolhas'],
                    'max' => $row['max_escolhas'],
                    // Aceita 't', true, 1 ou '1' independente do driver PDO
                    'obrigatorio' => ($row['obrigatorio'] === 't' || $row['obrigatorio'] === true || $row['obrigatorio'] === 1 || $row['obrigatorio'] === '1'),
                    'regra' => $row['regra_calculo'] ?? 'soma', // <-- AQUI ESTAVA FALTANDO
                    'itens' => []
                ];
            }
            if ($row['complemento_id']) {
                $grupos[$row['id']]['itens'][] = [
                    'id' => $row['complemento_id'],
                    'nome' => $row['complemento_nome'],
                    'preco' => $row['preco_adicional']
                ];
            }
        }
        return array_values($grupos);
    }

    public function criarGrupo($nome, $min, $max, $obrigatorio, $estabelecimento_id = 1, $regra = 'soma')
    {
        $stmt = $this->db->prepare("
            INSERT INTO grupos_complementos (estabelecimento_id, nome, min_escolhas, max_escolhas, obrigatorio, regra_calculo) 
            VALUES (:estab, :nome, :min, :max, :obrig, :regra)
        ");
        return $stmt->execute([
            'estab' => $estabelecimento_id,
            'nome' => $nome,
            'min' => (int) $min,
            'max' => (int) $max,
            'obrig' => $obrigatorio ? 'true' : 'false',
            'regra' => $regra
        ]);
    }

    public function atualizarGrupo($id, $nome, $min, $max, $obrigatorio, $regra)
    {
        $stmt = $this->db->prepare("
            UPDATE grupos_complementos 
            SET nome = :nome, 
                min_escolhas = :min, 
                max_escolhas = :max, 
                obrigatorio = :obrig, 
                regra_calculo = :regra 
            WHERE id = :id
        ");
        return $stmt->execute([
            'nome' => $nome,
            'min' => (int) $min,
            'max' => (int) $max,
            'obrig' => $obrigatorio ? 'true' : 'false',
            'regra' => $regra,
            'id' => (int) $id
        ]);
    }

    public function excluirGrupo($id)
    {
        $stmt = $this->db->prepare("UPDATE grupos_complementos SET excluido_em = now() WHERE id = :id");
        return $stmt->execute(['id' => $id]);
    }

    public function atualizarItem($id, $nome, $preco)
    {
        $stmt = $this->db->prepare("UPDATE complementos SET nome = :nome, preco_adicional = :preco WHERE id = :id");
        return $stmt->execute(['nome' => $nome, 'preco' => $preco, 'id' => $id]);
    }

    public function excluirItem($id)
    {
        $stmt = $this->db->prepare("UPDATE complementos SET excluido_em = now() WHERE id = :id");
        return $stmt->execute(['id' => $id]);
    }

    public function criarItem($grupo_id, $nome, $preco)
    {
        $stmt = $this->db->prepare("INSERT INTO complementos (grupo_id, nome, preco_adicional) VALUES (:grupo, :nome, :preco)");
        return $stmt->execute(['grupo' => $grupo_id, 'nome' => $nome, 'preco' => $preco]);
    }
}