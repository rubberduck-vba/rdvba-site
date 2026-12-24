interface PictureProps {
    /** The name both files share: `<name>-<width>.webp`, in public/images/. */
    name: string;
    /** The widths of the two files. */
    widths: readonly [number, number];
    /** The height of the first file. */
    height: number;
    alt: string;
    className?: string;
    /** Shown at the width of the second file, where the screen has the room. Otherwise, at the width of the first. */
    large?: boolean;
    /** Below the first screen: the browser gets it when the reader comes near. */
    lazy?: boolean;
}

/** A picture in two sizes: the browser gets the one its screen needs. */
export function Picture({ name, widths: [first, second], height, alt, className = '', large, lazy }: PictureProps) {
    const width = large ? second : first;
    const file = (size: number) => `/images/${name}-${size}.webp`;
    return (
        <img
            className={`img-fluid ${className}`} src={file(first)} srcSet={`${file(first)} ${first}w, ${file(second)} ${second}w`}
            sizes={large ? `(min-width: ${width}px) ${width}px, 100vw` : `${width}px`}
            width={width} height={Math.round(height * width / first)} alt={alt} loading={lazy ? 'lazy' : undefined}
        />
    );
}
