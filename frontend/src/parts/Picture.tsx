interface PictureProps {
    /** The name both files share: `<name>-<width>.webp`, in public/images/. */
    name: string;
    /** The widths of the two files. */
    widths: readonly [number, number];
    /** The height of the first file. */
    height: number;
    alt: string;
    className?: string;
    /** The width the picture is shown at, for a `sizes` attribute. The first file's, when there is none. */
    shownAt?: string;
    /** Below the first screen: the browser gets it when the reader comes near. */
    lazy?: boolean;
}

/** A picture in two sizes: the browser gets the one its screen needs. */
export function Picture({ name, widths: [small, large], height, alt, className = '', shownAt = `${small}px`, lazy }: PictureProps) {
    const file = (width: number) => `/images/${name}-${width}.webp`;
    return (
        <img
            className={`img-fluid ${className}`} src={file(small)} srcSet={`${file(small)} ${small}w, ${file(large)} ${large}w`} sizes={shownAt}
            width={small} height={height} alt={alt} loading={lazy ? 'lazy' : undefined}
        />
    );
}
