FROM rocker/r-ver:4.5.1
RUN echo 'options(repos = c(CRAN = "https://cloud.r-project.org"))' >>"${R_HOME}/etc/Rprofile.site"

LABEL org.opencontainers.image.vendor="National Research Council Canada" \
      org.opencontainers.image.authors="Lars Schreiber <lars.schreiber@nrc-cnrc.gc.ca>" \
      org.opencontainers.image.title="dada2-nf" \
      org.opencontainers.image.version="v1.3.1"

#Install necessary system packages (all the lib* things are necessary to extend the image with additional R packages)      
RUN apt-get update > /dev/null && \
    apt-get install --no-install-recommends --yes \
        wget \
        bzip2 \
        ca-certificates \
        tini \
        cutadapt \
        gzip \
        openjdk-17-jdk \
        libxml2 \
        libxt6 \
        zlib1g-dev \
        libbz2-dev \
        liblzma-dev \
        libpcre3-dev \
        libicu-dev \
        libjpeg-dev \
        libpng-dev \
        libxml2-dev \
        libgdal-dev \
        libglpk-dev \
        libssl-dev \
        libcurl4-openssl-dev \
        libuv1-dev \
        python3 \
        python3-pip \
        build-essential \
		cmake \
		pkg-config \
		git \
        > /dev/null && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Install all require R packages
RUN set -eux && \
	install2.r optparse R.utils readr BiocManager ggplot2 remotes vegan tidyr dplyr digest && \
	R -e 'BiocManager::install(c("ShortRead","Biostrings","phyloseq","DECIPHER","sangerseqR"), ask = F)' && \
	R -e 'remove.packages("BH")' && \
	R -e 'remotes::install_version("BH", version = "1.87.0-1", repos = "https://cloud.r-project.org")' && \
	R -e 'BiocManager::install("BiocParallel", force = TRUE)' && \
	R -e 'BiocManager::install(c("dada2"), ask = F)'

RUN set -eux && \
	R -e 'remotes::install_github("jbisanz/qiime2R")'

RUN set -eux && \
	R -e 'remotes::install_github("mammerlin/sangeranalyseR")' && \
    rm -rf /tmp/downloaded_packages

# Install numpy and pandas using pip
RUN pip3 install --break-system-packages numpy==2.4.4 pandas==3.0.2 ete3==3.1.3

#Copy dada2 scripts into container
COPY dada2_scripts /dada2_scripts

ENTRYPOINT ["tini", "--"]
CMD [ "/bin/bash" ]