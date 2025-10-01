# Documentação do Ambiente Docker Swarm com Portainer

## Visão Geral

Este ambiente foi criado com o objetivo de estudar e entender os fundamentos do **Docker Swarm** e do **Portainer**, incluindo suas configurações mais básicas. O ambiente consiste em duas instâncias EC2 configuradas via **Terraform**:

- **Manager**: inicializa o Swarm, cria o token de acesso e o salva no **AWS Systems Manager Parameter Store**. Também hospeda o **Portainer** para gerenciamento visual do Swarm.
- **Worker**: busca o token no Parameter Store e se registra automaticamente no cluster Swarm.

Além disso, foi criada uma **stack simples** para rodar uma aplicação web (`joaopedrot1912/panda-pet`) para testar a orquestração de containers.

---

## Infraestrutura

- **Provisionamento**: Terraform
- **Instâncias**: 2 x EC2 (Amazon Linux 2023)
- **Rede**: VPC default
- **Segurança**: Security Groups configurados para permitir comunicação necessária entre Manager e Worker, além do acesso ao Portainer

### Serviços

1. **Manager EC2**
   - Inicializa o Swarm (`docker swarm init`)
   - Gera o token do worker (`docker swarm join-token -q worker`)
   - Salva o token no Parameter Store (`swarm-worker-token`)
   - Roda o **Portainer** com volume para gerenciar containers

2. **Worker EC2**
   - Busca o token no Parameter Store
   - Se conecta automaticamente ao cluster Swarm do Manager

---

## Stack de Aplicação

Para testar o cluster, foi criada uma stack simples:

```yaml
version: '3.8'

services:
  panda-pet:
    image: joaopedrot1912/panda-pet:latest
    ports:
      - "80:80"
    restart: unless-stopped
```

# Guia de Passo a Passo:

## 1. Criar o arquivo `key.pub`
Na raiz do projeto, crie um arquivo chamado `key.pub` e insira a chave pública que será associada às instâncias EC2.

## 2. Inicializar o Terraform
No diretório do projeto, execute:
```bash
terraform init
```

Isso irá baixar os providers necessários e preparar o ambiente Terraform.

## 3. Verificar o plano de execução

```bash
terraform plan
```

Revise as mudanças que o Terraform irá aplicar, garantindo que as instâncias EC2 e recursos serão criados corretamente.

## 4. Aplicar a infraestrutura


```bash
terraform apply
```

Confirme a aplicação das mudanças quando solicitado.

## 5. Acessar o Portainer

1. Pegue o **IP público** da EC2 Manager:

```bash
terraform output manager_public_ip
```

2. Acesse no navegador: http://<IP_DO_MANAGER>:9000

3. Crie o usuário **admin** padrão e faça login.

## 6. Criar uma Stack
1. No Portainer, vá em **Stacks**.
2. Clique em **Add stack**.
3. Escolha um nome para a stack.
4. Use como template o arquivo localizado em: /app/panda-pet/docker-compose.yml (ou outro arquivo docker-compose que desejar.)
5. Clique em **Deploy the stack**.

## Resumo

Compreendi que o Portainer é uma ferramenta de gerenciamento de containers e clusters que permite monitorar e administrar aplicações de forma centralizada, simplificando a escalabilidade e a manutenção de serviços em ambientes Docker e Swarm. Ele oferece recursos de controle de acesso baseado em Roles, permitindo uma governança granular do ambiente, além de possibilitar o agrupamento de usuários em times, o que facilita a gestão de permissões e responsabilidades. Alguma dessas ferramentas só estão disponiveis no plano pago, mas resolvi estudar por cima pra entender o gerenciamento interno.
Também precisei estudar o Docker Swarm, uma ferramenta nativa do Docker que eu ainda não conhecia. Ela simplifica a criação e o gerenciamento de clusters, sem a complexidade de configurar um Kubernetes, o que pode reduzir significativamente os custos em projetos que não exigem uma solução tão robusta. O Swarm permite funcionalidades essenciais, como controlar a quantidade de réplicas de containers, realizar atualizações com rollback automático quando necessário e gerenciar a distribuição de serviços entre os nós do cluster, pelo que observei em alguns projetos e tutoriais, o Swarm possui um load balancer nativo, que permite rotear automaticamente o tráfego para os containers disponíveis nos diferentes nós do cluster.

O link do Projeto está aqui: https://github.com/joao1912/portainer-lab
