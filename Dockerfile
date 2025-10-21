FROM quay.io/jupyter/base-notebook:latest

USER root

# Install system dependencies
RUN apt-get update && apt-get install -y \
    build-essential \
    curl \
    git \
    wget \
    unzip \
    && rm -rf /var/lib/apt/lists/*

USER $NB_UID

# Install mamba for faster package management
RUN conda install mamba -n base -c conda-forge -y

# Create a conda environment for bioinformatics tools
RUN mamba create -n biotools python=3.10 -y

# Install bash kernel into biotools environment
RUN mamba install -n biotools -c conda-forge bash_kernel -y && \
    /opt/conda/envs/biotools/bin/python -m bash_kernel.install

# Install R and R packages
RUN mamba install -n biotools -c conda-forge -c bioconda -y \
    r-base \
    r-irkernel \
    r-ggplot2 \
    bioconductor-gdsfmt \
    bioconductor-snprelate

# Install Go kernel dependencies
RUN mamba install -n biotools -c conda-forge -y \
    go

# Install bioinformatics tools via conda/bioconda (excluding strelka for now)
RUN mamba install -n biotools -c bioconda -c conda-forge -y \
    bwa \
    samtools \
    fastp \
    fastqc \
    gatk4 \
    bcftools \
    freebayes \
    spades \
    snakemake \
    nextflow

# Create separate environment for strelka2 (requires Python 2.7)
RUN mamba create -n strelka -c bioconda -c conda-forge -y \
    python=2.7 \
    strelka

# Set up R kernel in the biotools environment (system-wide)
RUN bash -c "source activate biotools && \
    R -e \"IRkernel::installspec(name='biotools-r', displayname='R (biotools)', user=FALSE)\""

# Install JupyterLab and extensions
RUN mamba install -n base -c conda-forge -y \
    jupyterlab \
    nb_conda_kernels

# Create activation script for the biotools environment
RUN echo '#!/bin/bash' > /opt/conda/bin/activate-biotools && \
    echo 'source activate biotools' >> /opt/conda/bin/activate-biotools && \
    echo 'exec "$@"' >> /opt/conda/bin/activate-biotools && \
    chmod +x /opt/conda/bin/activate-biotools

# Create activation script for strelka environment
RUN echo '#!/bin/bash' > /opt/conda/bin/activate-strelka && \
    echo 'source activate strelka' >> /opt/conda/bin/activate-strelka && \
    echo 'exec "$@"' >> /opt/conda/bin/activate-strelka && \
    chmod +x /opt/conda/bin/activate-strelka

# Add both environments to PATH (biotools takes precedence)
ENV PATH="/opt/conda/envs/biotools/bin:/opt/conda/envs/strelka/bin:$PATH"

# Set environment variables
ENV JUPYTER_CONFIG_DIR=/home/jovyan/.jupyter
ENV JUPYTER_DATA_DIR=/home/jovyan/.local/share/jupyter
ENV JUPYTER_RUNTIME_DIR=/home/jovyan/.local/share/jupyter/runtime

# Expose JupyterLab port
EXPOSE 8888

# Set working directory
WORKDIR $HOME/work
