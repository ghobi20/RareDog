#!/bin/bash

#SBATCH --job-name=RareDog_launcher
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=5G
#SBATCH --output=/mnt/data/cgonzaga/sgamino/Dog_epilepsy_project/logs/RareDog_launcher_%A_%a.out
#SBATCH --error=/mnt/data/cgonzaga/sgamino/Dog_epilepsy_project/logs/rareDog_launcher_%A_%a.err
#SBATCH --chdir=/mnt/data/cgonzaga/sgamino/Dog_epilepsy_project/scripts/nextflow

module purge

# Carga tus modulos en la siguiente linea

module load nextflow/25.10.4
module load singularity/3.7.0

# Your script goes here

nextflow run Launcher.nf -with-report report.html -c Launcher.config -params-file params.json
