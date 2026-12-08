# Lab #9 — AWS Client VPN

- **Client VPN Endpoint** `FIAP-CLIENT-VPN` (autenticação mútua por certificado, `172.16.0.0/22`, UDP 443, split tunnel, logs no CloudWatch).
- **Associação** a 1 subnet privada (ou todas com `associate_all_subnets = true`).
- **Regra de autorização** para o CIDR da VPC.
- **SG** `FIAP-CLIENT-VPN-SG` nas ENIs do endpoint.
- **EC2 de teste** `FIAP-VPN-PRIVATE-TESTE` sem IP público, acessível só pela VPN.

## Pré-requisitos
`lab-01-02` aplicado. Um cliente OpenVPN: [AWS VPN Client](https://aws.amazon.com/vpn/client-vpn-download/) ou OpenVPN Connect.

### Certificados
**Opção A — automático (padrão, `generate_certificates = true`)**: o provider `tls` gera CA, servidor e cliente, importa no ACM e grava `fiap-client-vpn.ovpn` com os certificados embutidos. As chaves ficam no `terraform.tfstate` local (ignorado pelo Git) — aceitável para laboratório.

**Opção B — easy-rsa (como no roteiro do PDF)**:
```bash
git clone https://github.com/OpenVPN/easy-rsa.git && cd easy-rsa/easyrsa3
./easyrsa init-pki
./easyrsa build-ca nopass
./easyrsa --san=DNS:server build-server-full server nopass
./easyrsa build-client-full client1.domain.tld nopass
aws acm import-certificate --certificate fileb://pki/issued/server.crt \
  --private-key fileb://pki/private/server.key --certificate-chain fileb://pki/ca.crt
aws acm import-certificate --certificate fileb://pki/issued/client1.domain.tld.crt \
  --private-key fileb://pki/private/client1.domain.tld.key --certificate-chain fileb://pki/ca.crt
```
Use os ARNs em `server_certificate_arn` / `client_root_certificate_arn` com `generate_certificates = false`. Depois do apply:
```bash
aws ec2 export-client-vpn-client-configuration \
  --client-vpn-endpoint-id $(terraform output -raw client_vpn_endpoint_id) --output text > fiap.ovpn
```
e acrescente ao final do `fiap.ovpn`:
```
<cert>
(conteúdo de pki/issued/client1.domain.tld.crt)
</cert>
<key>
(conteúdo de pki/private/client1.domain.tld.key)
</key>
```
(Opcional: prefixe o host da linha `remote` com um nome aleatório, ex.: `remote abc.cvpn-endpoint-...`.)

## Aplicar
```bash
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform plan && terraform apply
```
A associação da subnet leva ~5–10 min até o endpoint ficar `available`.

## Testar
1. Importe `fiap-client-vpn.ovpn` no AWS VPN Client (*File > Manage Profiles > Add*) e conecte.
2. ```bash
   ping $(terraform output -raw private_test_instance_ip)
   ```
   A instância não tem IP público — só responde pela VPN.
3. Veja as conexões: *VPC > Client VPN Endpoints > Connections* ou o log group `/fiap/client-vpn`.

## Destruir
```bash
terraform destroy
rm -f fiap-client-vpn.ovpn
```

## Custo ⚠️
≈ US$ 0,10/h **por subnet associada** + US$ 0,05/h por conexão ativa — mesmo sem tráfego. Uma sessão de 2 h com 1 subnet ≈ US$ 0,30. **Sempre `terraform destroy` ao terminar.**
