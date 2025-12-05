# Terraform Libvirt - Gestion de VMs QEMU/KVM

Ce projet permet de créer et gérer des machines virtuelles Ubuntu avec QEMU/KVM et libvirt en utilisant Terraform. Il automatise la création de VMs avec cloud-init, la configuration réseau, et l'initialisation des systèmes.

## 📋 Table des matières

- [Prérequis](#prérequis)
- [Installation rapide](#installation-rapide)
- [Configuration](#configuration)
- [Utilisation](#utilisation)
- [Connexion SSH](#connexion-ssh)
- [Structure du projet](#structure-du-projet)
- [Dépannage](#dépannage)

## 🔧 Prérequis

- **Système d'exploitation** : Linux (Ubuntu/Debian recommandé)
- **Terraform** : Version 1.10.5 ou supérieure
- **QEMU/KVM** : Support matériel pour la virtualisation
- **Libvirt** : Daemon libvirt installé et configuré
- **Provider Terraform** : `terraform-provider-libvirt` ([dmacvicar/libvirt](https://registry.terraform.io/providers/dmacvicar/libvirt/latest))

### Vérification des prérequis

```bash
# Vérifier Terraform
terraform version

# Vérifier KVM
kvm-ok

# Vérifier libvirt
virsh version
```

## 🚀 Installation rapide

### Option 1 : Installation automatisée (recommandée)

Le script `setup-libvirt.sh` configure automatiquement votre environnement :

```bash
# Rendre le script exécutable
chmod +x script/setup-libvirt.sh

# Exécuter le script
./script/setup-libvirt.sh
```

Le script effectue automatiquement :
- ✅ Installation de QEMU/KVM et libvirt
- ✅ Création et configuration du pool de stockage "default"
- ✅ Configuration des permissions
- ✅ Ajout de votre utilisateur au groupe libvirt
- ✅ Téléchargement de l'image Ubuntu Cloud
- ✅ Redimensionnement de l'image (+50G)
- ✅ Mise à jour automatique de `variables.tf` (optionnel)

**Important** : Après l'exécution du script, déconnectez-vous et reconnectez-vous pour que les changements de groupe prennent effet.

### Option 2 : Installation manuelle

#### 1. Installer les dépendances

```bash
sudo apt update
sudo apt install -y qemu-kvm libvirt-daemon-system virt-manager genisoimage cpu-checker
```

#### 2. Vérifier KVM

```bash
kvm-ok
```

#### 3. Configurer libvirt

Modifier `/etc/libvirt/qemu.conf` :

```bash
sudo nano /etc/libvirt/qemu.conf
```

Changer :
```conf
# security_driver = "selinux"
```

En :
```conf
security_driver = "none"
```

Puis redémarrer libvirt :
```bash
sudo systemctl restart libvirtd
```

#### 4. Créer le pool de stockage

```bash
# Créer le répertoire
sudo mkdir -p /var/lib/libvirt/images/default

# Créer le pool
virsh pool-define-as default dir - - - - /var/lib/libvirt/images/default
virsh pool-build default
virsh pool-start default
virsh pool-autostart default

# Configurer les permissions
sudo chown libvirt-qemu:libvirt-qemu /var/lib/libvirt/images/default
sudo chmod 755 /var/lib/libvirt/images/default
```

#### 5. Ajouter l'utilisateur au groupe libvirt

```bash
sudo usermod -aG libvirt $USER
```

Déconnectez-vous et reconnectez-vous.

## ⚙️ Configuration

### Variables principales

Le fichier `variables.tf` contient toutes les variables configurables :

#### Image Ubuntu

```hcl
variable "ubuntu_24_img_url" {
  default = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
}
```

#### Clés SSH

```hcl
variable "ssh_keys" {
  type = list(string)
  default = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIuu0MajRls+OsfzEY4fMixL6sYDOpAWvavFVNOQPCcd gallagher@Gallagher",
  ]
}
```

**⚠️ Important** : Remplacez cette clé par votre propre clé SSH publique.

#### Mot de passe root

```hcl
variable "root_password" {
  default = "123"
  sensitive = true
}
```

**⚠️ Sécurité** : Changez ce mot de passe en production !

#### Configuration des VMs

```hcl
variable "vms" {
  default = {
    "vm1" = {
      vm_hostname = "vm1"
      memory      = 4      # GB
      vcpu        = 4
      disk        = 30     # GB
      networks = [
        { network_name = "internal" },
        { network_name = "default" }
      ]
    },
  }
}
```

Vous pouvez ajouter plusieurs VMs en ajoutant des entrées dans cette map.

#### Configuration réseau

```hcl
variable "network_config" {
  default = {
    name      = "internal"
    autostart = true
    mode      = "none"
    domain    = "armon.ir"
    addresses = ["10.198.12.0/24"]
    dns_hosts = [
      { hostname = "web1", ip = "10.198.12.10" },
      # ...
    ]
  }
}
```

## 📖 Utilisation

### Initialisation

```bash
# Initialiser Terraform
terraform init
```

### Validation

```bash
# Valider la configuration
terraform validate
```

### Planification

```bash
# Voir ce qui sera créé
terraform plan
```

### Création des ressources

```bash
# Appliquer la configuration
terraform apply

# Ou avec auto-approval
terraform apply -auto-approve
```

### Affichage des sorties

```bash
# Voir les adresses IP des VMs
terraform output ips
```

### Destruction des ressources

```bash
# Détruire toutes les ressources
terraform destroy

# Ou avec auto-approval
terraform destroy -auto-approve
```

## 🔐 Connexion SSH

### Méthode 1 : Récupérer les IPs via Terraform

```bash
# Afficher les adresses IP
terraform output ips
```

Exemple de sortie :
```
ips = {
  "vm1" = {
    "default" = ["192.168.122.10"]
    "internal" = ["10.198.12.5"]
  }
}
```

### Méthode 2 : Vérifier avec virsh

```bash
# Lister les VMs
virsh list --all

# Obtenir les IPs d'une VM
virsh domifaddr vm1
```

### Connexion SSH

#### Avec mot de passe root

```bash
# Se connecter avec le mot de passe root
ssh root@<IP_ADRESSE>

# Exemple
ssh root@192.168.122.10
# Mot de passe : 123 (par défaut)
```

#### Avec clé SSH

Si votre clé SSH est configurée dans `variables.tf` :

```bash
# Connexion automatique avec votre clé
ssh root@<IP_ADRESSE>

# Ou spécifier la clé explicitement
ssh -i ~/.ssh/id_ed25519 root@<IP_ADRESSE>
```

#### Par hostname (si DNS configuré)

```bash
# Si le domaine est configuré (ex: armon.ir)
ssh root@vm1.armon.ir
```

### Informations de connexion par défaut

- **Utilisateur** : `root`
- **Mot de passe** : `123` (défini dans `variables.tf`)
- **Connexion root SSH** : Activée
- **Clés SSH** : Configurées dans `variables.tf`

## 📁 Structure du projet

```
terraform-libvirt-sample-main/
├── config/
│   ├── cloud-init.tpl.yml      # Template cloud-init pour les VMs
│   └── network_config.yml       # Configuration réseau Netplan
├── script/
│   ├── setup-libvirt.sh        # Script d'installation automatique
│   └── jammy-server-cloudimg-amd64.img  # Image Ubuntu (téléchargée)
├── internal-network.tf         # Définition du réseau virtuel
├── main.tf                     # Ressources principales (VMs, disques, cloud-init)
├── outputs.tf                  # Sorties Terraform (IPs)
├── providers.tf                # Configuration des providers
└── variables.tf                # Variables configurables
```

### Description des fichiers

- **`providers.tf`** : Configuration du provider libvirt
- **`variables.tf`** : Toutes les variables du projet
- **`main.tf`** : 
  - Data sources pour les templates cloud-init
  - Volumes de disques (base et dérivés)
  - Disques cloud-init
  - Domaines libvirt (VMs)
- **`internal-network.tf`** : Réseau virtuel avec DNS
- **`outputs.tf`** : Affichage des adresses IP des VMs
- **`config/cloud-init.tpl.yml`** : Template cloud-init avec variables
- **`config/network_config.yml`** : Configuration réseau Netplan

## 🔍 Dépannage

### Erreur : "spice graphics are not supported"

**Solution** : Le type de graphique a été changé de `spice` à `vnc` dans `main.tf`. Si vous avez encore cette erreur, vérifiez que vous utilisez la dernière version.

### Erreur : "permission denied"

**Solutions** :
```bash
# Vérifier que vous êtes dans le groupe libvirt
groups

# Si absent, ajouter l'utilisateur
sudo usermod -aG libvirt $USER

# Déconnecter et reconnecter la session
```

### Erreur : "storage pool not found"

**Solution** :
```bash
# Vérifier que le pool existe
virsh pool-list --all

# Créer le pool si nécessaire (voir installation manuelle)
```

### La VM ne démarre pas

**Vérifications** :
```bash
# Vérifier l'état de la VM
virsh list --all

# Voir les logs
virsh console vm1

# Vérifier les ressources système
free -h
df -h
```

### Problème de connexion SSH

**Vérifications** :
```bash
# Vérifier que la VM a une IP
virsh domifaddr vm1

# Vérifier que SSH écoute dans la VM
virsh console vm1
# Puis dans la VM :
systemctl status sshd

# Vérifier le firewall
sudo ufw status
```

### Terraform reste bloqué sur "wait_for_lease"

**Note** : Si vous configurez une IP statique, Terraform peut rester bloqué. C'est un comportement connu. Vous pouvez interrompre avec `Ctrl+C` et vous connecter manuellement en SSH.

## 📝 Notes importantes

- ⚠️ **Sécurité** : Changez le mot de passe root par défaut en production
- ⚠️ **Clés SSH** : Remplacez les clés SSH par défaut par vos propres clés
- ⚠️ **Réseau** : Le réseau "default" utilise NAT (192.168.122.0/24)
- ⚠️ **Réseau interne** : Le réseau "internal" est isolé (10.198.12.0/24)
- 💡 **Performance** : Les disques utilisent le format qcow2 avec copy-on-write
- 💡 **Cloud-init** : Les VMs sont initialisées automatiquement au premier démarrage

## 🤝 Contribution

Les contributions sont les bienvenues ! N'hésitez pas à ouvrir une issue ou une pull request.

## 📄 Licence

Ce projet est fourni tel quel, sans garantie.

## 🙏 Remerciements

- Provider Terraform libvirt : [dmacvicar/libvirt](https://github.com/dmacvicar/terraform-provider-libvirt)
- Images Ubuntu Cloud : [cloud-images.ubuntu.com](https://cloud-images.ubuntu.com/)

---


