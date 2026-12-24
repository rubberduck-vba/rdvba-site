/** The company's logo, in the drawing that suits each theme. */
export const Logo = ({ width, alt }: { width: number; alt: string }) => {
    const height = Math.round(width * 91 / 111);
    return (
        <>
            <img className="only-light" src="/images/vector-ducky.svg" width={width} height={height} alt={alt} />
            <img className="only-dark" src="/images/vector-ducky-light.svg" width={width} height={height} alt={alt} />
        </>
    );
};
